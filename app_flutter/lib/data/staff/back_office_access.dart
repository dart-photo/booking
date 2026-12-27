// lib/data/staff/back_office_access.dart
import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener, immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/my_staff_role_provider.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// The staff roles with work in the app (S23). `creator` is not one: it has
/// the S29 tools.
enum BackOfficeRole {
  admin,
  finance,
  support,
  sales;

  /// Null for a customer, `creator` and any role this app does not know.
  static BackOfficeRole? fromCode(String? code) => values.asNameMap()[code];
}

/// The queues of S23.09; the name is the last part of the route.
enum StaffQueue {
  inbox,
  reports,
  disputes,
  awards,
  payouts,
  refunds,
  verifications,
}

/// What each role sees on the phone. It only shows and hides: the server
/// decides every call.
Set<StaffQueue> staffQueuesOf(BackOfficeRole role) => switch (role) {
  BackOfficeRole.admin => StaffQueue.values.toSet(),
  BackOfficeRole.support => const {
    StaffQueue.inbox,
    StaffQueue.reports,
    StaffQueue.disputes,
    StaffQueue.awards,
    StaffQueue.verifications,
  },
  BackOfficeRole.sales => const {StaffQueue.inbox},
  BackOfficeRole.finance => const {StaffQueue.payouts, StaffQueue.refunds},
};

/// How long after a sign-in the back office stays open on the phone.
const staffSessionMaxAge = Duration(hours: 12);

/// What the signed-in user may open under `/internal/staff`. Kept in memory
/// only.
@immutable
sealed class BackOfficeAccess {
  const BackOfficeAccess({this.uid});

  /// The user this answer was read for.
  final String? uid;

  List<Object?> get _props => [uid];

  @override
  bool operator ==(Object other) {
    if (other is! BackOfficeAccess || other.runtimeType != runtimeType) {
      return false;
    }
    final a = _props, b = other._props;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(_props));
}

/// Signed out, a customer, `creator` or an unknown role.
class BackOfficeNone extends BackOfficeAccess {
  const BackOfficeNone({super.uid});
}

/// Staff who must confirm it is them first (S23.09-locked).
class BackOfficeLocked extends BackOfficeAccess {
  const BackOfficeLocked({
    super.uid,
    required this.role,
    this.enrolOnWeb = false,
  });

  final BackOfficeRole role;

  /// No second factor yet; it is set up on the dashboard, not here.
  final bool enrolOnWeb;

  @override
  List<Object?> get _props => [uid, role, enrolOnWeb];
}

/// The server could not be asked; no earlier answer is used instead.
class BackOfficeUnavailable extends BackOfficeAccess {
  const BackOfficeUnavailable({super.uid});
}

class BackOfficeOpen extends BackOfficeAccess {
  const BackOfficeOpen({
    super.uid,
    required this.role,
    required this.displayName,
    required this.expiresAt,
  });

  final BackOfficeRole role;
  final String? displayName;

  /// UTC; from this instant on the access is [BackOfficeLocked].
  final DateTime expiresAt;

  @override
  List<Object?> get _props => [uid, role, displayName, expiresAt];
}

Never _malformed() => throw const ApiException(200, ApiException.malformed);

({String? role, String? displayName, DateTime authTime}) _sessionFromJson(
  Object? json,
  String uid,
) {
  if (json is! Map<String, dynamic> || json['uid'] != uid) _malformed();
  final (role, name, at) = (
    json['role'],
    json['displayName'],
    json['authTime'],
  );
  final authTime = at is String ? DateTime.tryParse(at) : null;
  if (role is! String? || name is! String? || authTime == null) _malformed();
  return (role: role, displayName: name, authTime: authTime.toUtc());
}

/// The server's answer for one user, before the 12 hours are applied. Asks
/// the staff route only for a back-office role that needs no step-up.
final _answerProvider = FutureProvider.autoDispose
    .family<BackOfficeAccess, String>((ref, uid) async {
      BackOfficeRole? role;
      var enrolOnWeb = false;
      try {
        final mine = await ref.watch(myStaffRoleProvider(uid).future);
        role = BackOfficeRole.fromCode(mine.role);
        if (role == null) return BackOfficeNone(uid: uid);
        enrolOnWeb = !mine.mfaEnrolled;
        if (mine.stepUpRequired) {
          return BackOfficeLocked(uid: uid, role: role, enrolOnWeb: enrolOnWeb);
        }
        final session = _sessionFromJson(
          await ref.read(apiClientProvider).get(StaffPaths.me),
          uid,
        );
        role = BackOfficeRole.fromCode(session.role);
        if (role == null) return BackOfficeNone(uid: uid);
        return BackOfficeOpen(
          uid: uid,
          role: role,
          displayName: session.displayName,
          expiresAt: session.authTime.add(staffSessionMaxAge),
        );
      } on ApiException catch (e) {
        if (role != null && (e.status == 401 || e.code == 'mfa_required')) {
          return BackOfficeLocked(uid: uid, role: role, enrolOnWeb: enrolOnWeb);
        }
        // The role route refused (or does not exist), or the role is gone.
        if (e.status == 401 || e.status == 403 || e.status == 404) {
          return BackOfficeNone(uid: uid);
        }
        return BackOfficeUnavailable(uid: uid);
      } on Object {
        // Anything unexpected keeps the back office closed.
        return BackOfficeUnavailable(uid: uid);
      }
    }, retry: (_, _) => null);

/// The user whose session a staff call just refused; null otherwise, and again
/// after any change of user.
class _RefusedSession extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(authStateProvider.select((auth) => auth.value?.uid));
    return null;
  }

  void refuse(String? uid) => state = uid;
  void clear() => state = null;
}

final _refusedSessionProvider = NotifierProvider<_RefusedSession, String?>(
  _RefusedSession.new,
);

/// The signed-in user's back-office access. Turns into [BackOfficeLocked] by
/// itself at [BackOfficeOpen.expiresAt]. While an account switch loads, the
/// async value may still carry the previous user's answer: read it through
/// [backOfficeAccessFor].
final backOfficeAccessProvider = FutureProvider<BackOfficeAccess>((ref) {
  // Off only in tests: the role request is the collector's.
  if (!ref.watch(viewpointsEnabledProvider)) return const BackOfficeNone();
  final auth = ref.watch(authStateProvider);
  if (!auth.hasValue) {
    if (auth.hasError) return const BackOfficeNone();
    return ref.watch(authStateProvider.future).then((user) {
      if (user == null || !ref.mounted) return const BackOfficeNone();
      return ref
          .watch(_answerProvider(user.uid).future)
          .then((answer) => _untilExpiry(ref, answer));
    });
  }
  final uid = auth.value?.uid;
  if (uid == null) return const BackOfficeNone();
  final answer = ref.watch(_answerProvider(uid));
  // A refresh for the same user keeps the last answer, still under the clock.
  if (answer.hasValue) return _untilExpiry(ref, answer.requireValue);
  return ref
      .watch(_answerProvider(uid).future)
      .then((answer) => _untilExpiry(ref, answer));
}, retry: (_, _) => null);

/// Applies the 12 hours to [answer]; an open one is looked at again when they
/// are over, and whenever the app changes lifecycle state (timers do not run
/// in the background).
BackOfficeAccess _untilExpiry(Ref ref, BackOfficeAccess answer) {
  if (answer is! BackOfficeOpen || !ref.mounted) return answer;
  final now = ref.read(clockProvider);
  bool expired() => !now().isBefore(answer.expiresAt);
  if (expired() || ref.watch(_refusedSessionProvider) == answer.uid) {
    return BackOfficeLocked(uid: answer.uid, role: answer.role);
  }
  final timer = Timer(answer.expiresAt.difference(now()), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(
    onStateChange: (_) {
      if (expired()) ref.invalidateSelf();
    },
  );
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
  return answer;
}

/// The access of [uid], the signed-in user; null while it is not known (still
/// loading, or the value is the previous user's).
BackOfficeAccess? backOfficeAccessFor(
  AsyncValue<BackOfficeAccess> access,
  String? uid,
) {
  if (access.hasError) return BackOfficeUnavailable(uid: uid);
  final value = access.value;
  if (value == null || (value.uid != uid && access.isLoading)) return null;
  return value.uid == uid || value is BackOfficeNone
      ? value
      : BackOfficeNone(uid: uid);
}

/// Locks the back office now, without asking anyone: a staff call was answered
/// `mfa_required` or 401. [refreshBackOfficeAccess] opens it again.
void lockBackOffice(WidgetRef ref) => ref
    .read(_refusedSessionProvider.notifier)
    .refuse(ref.read(authStateProvider).value?.uid);

/// Asks the server again: after a step-up, a lost role, or a failed request.
/// Refreshes the shared role answer, so the S29 collector follows.
Future<BackOfficeAccess> refreshBackOfficeAccess(WidgetRef ref) async {
  // The answer may replace the widget that asked for it.
  final container = ProviderScope.containerOf(ref.context, listen: false);
  final uid = container.read(authStateProvider).value?.uid;
  container.invalidate(myStaffRoleProvider);
  container.invalidate(_answerProvider);
  if (uid != null) await container.read(_answerProvider(uid).future);
  // Only now: until the server answered, a refused session stays locked.
  container.read(_refusedSessionProvider.notifier).clear();
  return container.read(backOfficeAccessProvider.future);
}
