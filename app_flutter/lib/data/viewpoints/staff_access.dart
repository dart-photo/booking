// lib/data/viewpoints/staff_access.dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/staff/my_staff_role_provider.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// What the signed-in user may do in the internal collector (D5).
enum StaffAccessKind {
  /// No collector role (customers, and staff roles that do not collect).
  none,

  /// A collector whose server session needs the TOTP code before staff calls.
  needsSecondFactor,

  /// A collector who has not enrolled a TOTP factor yet (done on the web).
  enrolTotp,

  /// A collector who may use the internal tools now.
  staff,
}

@immutable
class StaffAccess {
  const StaffAccess.none()
    : kind = StaffAccessKind.none,
      role = null,
      fromCache = false,
      uid = null;
  const StaffAccess.needsSecondFactor(CollectorRole this.role)
    : kind = StaffAccessKind.needsSecondFactor,
      fromCache = false,
      uid = null;
  const StaffAccess.enrolTotp(CollectorRole this.role)
    : kind = StaffAccessKind.enrolTotp,
      fromCache = false,
      uid = null;
  const StaffAccess.staff(CollectorRole this.role, {this.fromCache = false})
    : kind = StaffAccessKind.staff,
      uid = null;
  const StaffAccess._(this.kind, this.role, this.fromCache, this.uid);

  final StaffAccessKind kind;
  final CollectorRole? role;

  /// The answer is the one stored on this device (the server was out of
  /// reach), not a fresh one.
  final bool fromCache;

  /// The user this answer was read for; set by [staffAccessProvider] (null
  /// for a hand-made value). Not part of equality.
  final String? uid;

  /// This answer, marked as read for [uid].
  StaffAccess forUser(String? uid) => StaffAccess._(kind, role, fromCache, uid);

  bool get isCollector => kind == StaffAccessKind.staff;
  bool get isAdmin => isCollector && role == CollectorRole.admin;

  @override
  bool operator ==(Object other) =>
      other is StaffAccess &&
      other.kind == kind &&
      other.role == role &&
      other.fromCache == fromCache;

  @override
  int get hashCode => Object.hash(kind, role, fromCache);

  @override
  String toString() => 'StaffAccess($kind, $role, fromCache: $fromCache)';
}

/// D5: the server's answer mapped to what the app shows.
StaffAccess staffAccessOf(MyStaffRole r) {
  final role = r.collectorRole;
  if (role == null) return const StaffAccess.none();
  if (!r.stepUpRequired) return StaffAccess.staff(role);
  return r.mfaEnrolled
      ? StaffAccess.needsSecondFactor(role)
      : StaffAccess.enrolTotp(role);
}

String _prefKey(String uid) => 'viewpoints.staffRole.$uid';

MyStaffRole? _stored(SharedPreferences prefs, String uid) {
  final raw = prefs.getString(_prefKey(uid));
  if (raw == null) return null;
  try {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return MyStaffRole(
      role: j['role'] as String?,
      mfaEnrolled: j['mfaEnrolled'] == true,
      stepUpRequired: j['stepUpRequired'] == true,
    );
  } on Object {
    return null;
  }
}

/// D5, D6: one `GET /v1/me/staff-role` for a signed-in user while the slice
/// is on (it is not a staff path, so customers may call it). A server that
/// cannot be reached answers with the last stored answer of this user; a
/// server without the route (404) answers none and keeps the stored one.
Future<StaffAccess> resolveStaffAccess({
  required bool enabled,
  required AuthUser? user,
  required Future<MyStaffRole> Function() myStaffRole,
  required SharedPreferences prefs,
}) async {
  if (!enabled || user == null) return const StaffAccess.none();
  try {
    final answer = await myStaffRole();
    if (answer.collectorRole == null) {
      await prefs.remove(_prefKey(user.uid));
    } else {
      await prefs.setString(
        _prefKey(user.uid),
        jsonEncode({
          'role': answer.role,
          'mfaEnrolled': answer.mfaEnrolled,
          'stepUpRequired': answer.stepUpRequired,
        }),
      );
    }
    return staffAccessOf(answer);
  } on ApiException catch (e) {
    if (e.status == 404) return const StaffAccess.none();
    if (e.code == ApiException.network || e.status >= 500) {
      final stored = _stored(prefs, user.uid);
      final access = stored == null ? null : staffAccessOf(stored);
      if (access == null) return const StaffAccess.none();
      return switch (access.kind) {
        StaffAccessKind.staff => StaffAccess.staff(
          access.role!,
          fromCache: true,
        ),
        _ => access,
      };
    }
    return const StaffAccess.none();
  }
}

/// Whether the collector access is still unknown for [uid], the signed-in
/// user: nothing yet, or a reload after an account switch whose value is
/// still the previous user's answer. A reload for the same user (a step-up
/// refresh) keeps its answer.
bool staffAccessPending(AsyncValue<StaffAccess> access, String? uid) {
  if (!access.hasValue && !access.hasError) return true;
  return access.isLoading && access.value != null && access.value!.uid != uid;
}

final _staffUidProvider = FutureProvider<String?>(
  (ref) async => (await ref.watch(authStateProvider.future))?.uid,
);

/// The signed-in user's collector access; one call per uid per app session,
/// shared with the back office ([myStaffRoleProvider]).
/// Everything internal reads this (after [viewpointsEnabledProvider]).
final staffAccessProvider = FutureProvider<StaffAccess>((ref) async {
  final enabled = ref.watch(viewpointsEnabledProvider);
  if (!enabled) return const StaffAccess.none();
  final uid = await ref.watch(_staffUidProvider.future);
  final user = ref.read(authRepositoryProvider).currentUser;
  if (uid == null || user == null || user.uid != uid) {
    return const StaffAccess.none().forUser(uid);
  }
  final access = await resolveStaffAccess(
    enabled: enabled,
    user: user,
    myStaffRole: () => ref.watch(myStaffRoleProvider(uid).future),
    prefs: ref.read(sharedPreferencesProvider),
  );
  return access.forUser(uid);
});

/// After a TOTP step-up (or any sign-in change the server must confirm):
/// asks the server once more.
Future<void> refreshStaffAccess(WidgetRef ref) async {
  ref.invalidate(myStaffRoleProvider);
  ref.invalidate(staffAccessProvider);
  await ref.read(staffAccessProvider.future);
}

/// The route guard of `/internal/*`. Null while the answer is loading (the
/// router asks again when it arrives). Anything but staff goes home;
/// [adminOnly] routes send a creator to the list. [localQueue] lets a user
/// without a role open the list to see what is still on this device (D18).
String? internalRedirect(
  StaffAccess? access, {
  bool adminOnly = false,
  bool localQueue = false,
}) {
  if (access == null) return null;
  if (!access.isCollector) {
    return localQueue && access.kind == StaffAccessKind.none
        ? null
        : AppTab.home.path;
  }
  if (adminOnly && !access.isAdmin) return '/internal/viewpoints';
  return null;
}
