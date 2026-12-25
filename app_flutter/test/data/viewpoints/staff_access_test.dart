import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

import '../../support/fake_viewpoints_repository.dart';
import '../../support/viewpoints_world.dart';

const _key = 'viewpoints.staffRole.u-me';
const _me = AuthUser(uid: 'u-me');

MyStaffRole _role(String? role, {bool step = false, bool enrolled = true}) =>
    MyStaffRole(role: role, mfaEnrolled: enrolled, stepUpRequired: step);

String _stored(String role, {bool step = false}) =>
    jsonEncode({'role': role, 'mfaEnrolled': true, 'stepUpRequired': step});

void main() {
  late FakeStaffViewpointsRepository staff;
  late MemoryPrefs prefs;
  late FakeAuthRepository auth;

  setUp(() {
    staff = FakeStaffViewpointsRepository(myRole: _role(null));
    prefs = MemoryPrefs();
    auth = FakeAuthRepository(initialUser: _me);
  });

  ProviderContainer container({bool enabled = true}) {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        viewpointsEnabledProvider.overrideWithValue(enabled),
        staffViewpointsRepositoryProvider.overrideWithValue(staff),
        authRepositoryProvider.overrideWithValue(auth),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    // Riverpod pauses a provider nobody listens to (the auth stream).
    c.listen(staffAccessProvider, (_, _) {});
    addTearDown(c.dispose);
    return c;
  }

  Future<StaffAccess> resolve({bool enabled = true, AuthUser? user = _me}) =>
      resolveStaffAccess(
        enabled: enabled,
        user: user,
        myStaffRole: staff.myStaffRole,
        prefs: prefs,
      );

  test('staffAccessOf maps the server answer (D5)', () {
    expect(staffAccessOf(_role(null)), const StaffAccess.none());
    expect(
      staffAccessOf(_role('finance', step: true)),
      const StaffAccess.none(),
    );
    expect(staffAccessOf(_role('support')), const StaffAccess.none());
    expect(staffAccessOf(_role('sales')), const StaffAccess.none());
    expect(
      staffAccessOf(_role('creator')),
      const StaffAccess.staff(CollectorRole.creator),
    );
    expect(
      staffAccessOf(_role('admin', step: true)),
      const StaffAccess.needsSecondFactor(CollectorRole.admin),
    );
    expect(
      staffAccessOf(_role('creator', step: true, enrolled: false)),
      const StaffAccess.enrolTotp(CollectorRole.creator),
    );
    expect(staffAccessOf(_role('admin')).isAdmin, isTrue);
    expect(staffAccessOf(_role('creator')).isAdmin, isFalse);
    expect(staffAccessOf(_role('admin', step: true)).isCollector, isFalse);
  });

  test('a customer makes one /v1/me/staff-role call and no /v1/staff '
      'request', () async {
    final c = container();
    expect(await c.read(staffAccessProvider.future), const StaffAccess.none());
    expect(await c.read(staffAccessProvider.future), const StaffAccess.none());
    expect(staff.calls, ['GET /v1/me/staff-role']);
  });

  test('role null hides internal mode and clears the stored role', () async {
    prefs.values[_key] = _stored('creator');
    expect(await resolve(), const StaffAccess.none());
    expect(prefs.values.containsKey(_key), isFalse);
  });

  test('a role that does not collect clears the stored role too', () async {
    prefs.values[_key] = _stored('creator');
    staff.myRole = _role('finance');
    expect(await resolve(), const StaffAccess.none());
    expect(prefs.values.containsKey(_key), isFalse);
  });

  test('creator without step-up is staff and the answer is stored', () async {
    staff.myRole = _role('creator');
    expect(await resolve(), const StaffAccess.staff(CollectorRole.creator));
    expect(jsonDecode(prefs.values[_key]! as String), {
      'role': 'creator',
      'mfaEnrolled': true,
      'stepUpRequired': false,
    });
  });

  test(
    'network with a stored admin answer is staff(admin) from cache',
    () async {
      prefs.values[_key] = _stored('admin');
      staff.failNext(
        'myStaffRole',
        const ApiException(0, ApiException.network),
      );
      final a = await resolve();
      expect(a, const StaffAccess.staff(CollectorRole.admin, fromCache: true));
      expect(a.fromCache, isTrue);
      expect(a.isAdmin, isTrue);
    },
  );

  test('500 with a stored answer is from cache', () async {
    prefs.values[_key] = _stored('creator');
    staff.failNext('myStaffRole', const ApiException(503, 'unavailable'));
    expect(
      await resolve(),
      const StaffAccess.staff(CollectorRole.creator, fromCache: true),
    );
  });

  test(
    'a stored answer that needed a step-up stays needsSecondFactor',
    () async {
      prefs.values[_key] = _stored('creator', step: true);
      staff.failNext(
        'myStaffRole',
        const ApiException(0, ApiException.network),
      );
      expect(
        await resolve(),
        const StaffAccess.needsSecondFactor(CollectorRole.creator),
      );
    },
  );

  test('network without a stored answer is none', () async {
    staff.failNext('myStaffRole', const ApiException(0, ApiException.network));
    expect(await resolve(), const StaffAccess.none());
  });

  test('404 (be#82 missing) is none and the stored answer is kept', () async {
    prefs.values[_key] = _stored('creator');
    staff.failNext('myStaffRole', const ApiException(404, 'not_found'));
    expect(await resolve(), const StaffAccess.none());
    expect(prefs.values[_key], _stored('creator'));
  });

  test('a stored answer of another uid is not used', () async {
    prefs.values['viewpoints.staffRole.u-other'] = _stored('admin');
    staff.failNext('myStaffRole', const ApiException(0, ApiException.network));
    expect(await resolve(), const StaffAccess.none());
  });

  test('disabled slice or signed out: none without any call', () async {
    expect(await resolve(enabled: false), const StaffAccess.none());
    expect(await resolve(user: null), const StaffAccess.none());
    final c = container(enabled: false);
    expect(await c.read(staffAccessProvider.future), const StaffAccess.none());
    expect(staff.calls, isEmpty);
  });

  testWidgets('after a step-up the provider calls once more and becomes '
      'staff', (tester) async {
    staff.myRole = _role('creator', step: true);
    late WidgetRef captured;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          viewpointsEnabledProvider.overrideWithValue(true),
          staffViewpointsRepositoryProvider.overrideWithValue(staff),
          authRepositoryProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            captured = ref;
            return Text(
              '${ref.watch(staffAccessProvider).value?.kind}',
              textDirection: TextDirection.ltr,
            );
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('StaffAccessKind.needsSecondFactor'), findsOneWidget);
    staff.myRole = _role('creator');
    await refreshStaffAccess(captured);
    await tester.pump();
    expect(find.text('StaffAccessKind.staff'), findsOneWidget);
    expect(staff.calls, hasLength(2));
  });

  test('internalRedirect', () {
    expect(internalRedirect(null), isNull);
    expect(internalRedirect(const StaffAccess.none()), '/home');
    expect(
      internalRedirect(
        const StaffAccess.needsSecondFactor(CollectorRole.admin),
      ),
      '/home',
    );
    expect(
      internalRedirect(const StaffAccess.enrolTotp(CollectorRole.creator)),
      '/home',
    );
    const creator = StaffAccess.staff(CollectorRole.creator);
    const admin = StaffAccess.staff(CollectorRole.admin);
    expect(internalRedirect(creator), isNull);
    expect(internalRedirect(creator, adminOnly: true), '/internal/viewpoints');
    expect(internalRedirect(admin, adminOnly: true), isNull);
    // D18: a lost role may still open the list of what is queued locally.
    expect(
      internalRedirect(const StaffAccess.none(), localQueue: true),
      isNull,
    );
    expect(
      internalRedirect(
        const StaffAccess.enrolTotp(CollectorRole.creator),
        localQueue: true,
      ),
      '/home',
    );
  });
}
