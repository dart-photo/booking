import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

import '../../support/viewpoints_world.dart';
import '../http/contract_schema.dart';
import '../http/mock_api.dart';

const _rolePath = 'GET /v1/me/staff-role';
const _mePath = 'GET /v1/staff/me';
final _signedInAt = DateTime.utc(2026, 12, 27, 8);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockApi api;
  late FakeAuthRepository auth;
  late MemoryPrefs prefs;
  late DateTime now;

  Map<String, Object?> roleJson(
    String? role, {
    bool step = false,
    bool enrolled = true,
  }) => {'role': role, 'mfaEnrolled': enrolled, 'stepUpRequired': step};

  Map<String, Object?> sessionJson(String? role, {String uid = 'u-me'}) => {
    'uid': uid,
    'email': 'staff@example.test',
    'displayName': 'Ngọc Anh',
    'role': role,
    'mfa': true,
    'authTime': _signedInAt.toIso8601String(),
    'studioOwner': false,
  };

  void serve(String? role, {bool step = false, bool enrolled = true}) {
    api.routes[_rolePath] = (_) =>
        (200, roleJson(role, step: step, enrolled: enrolled));
    api.routes[_mePath] = (_) => (200, sessionJson(role));
  }

  setUp(() {
    api = MockApi();
    auth = FakeAuthRepository(initialUser: const AuthUser(uid: 'u-me'));
    prefs = MemoryPrefs();
    now = _signedInAt.add(const Duration(hours: 1));
  });

  ProviderContainer container({bool enabled = true}) {
    final c = ProviderContainer(
      overrides: [
        viewpointsEnabledProvider.overrideWithValue(enabled),
        apiClientProvider.overrideWithValue(api.api()),
        authRepositoryProvider.overrideWithValue(auth),
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<BackOfficeAccess> resolve([ProviderContainer? c]) {
    final box = c ?? container();
    box.listen(backOfficeAccessProvider, (_, _) {});
    return box.read(backOfficeAccessProvider.future);
  }

  BackOfficeOpen open(BackOfficeRole role) => BackOfficeOpen(
    uid: 'u-me',
    role: role,
    displayName: 'Ngọc Anh',
    expiresAt: _signedInAt.add(const Duration(hours: 12)),
  );

  test('the fixtures follow the contract', () {
    golden(roleJson('support'), 'MyStaffRole');
    golden(sessionJson('support'), 'StaffSession');
  });

  test('staffQueuesOf follows the table of #444', () {
    expect(staffQueuesOf(BackOfficeRole.admin), StaffQueue.values.toSet());
    expect(staffQueuesOf(BackOfficeRole.support), {
      StaffQueue.inbox,
      StaffQueue.reports,
      StaffQueue.disputes,
      StaffQueue.awards,
      StaffQueue.verifications,
    });
    expect(staffQueuesOf(BackOfficeRole.sales), {StaffQueue.inbox});
    expect(staffQueuesOf(BackOfficeRole.finance), {
      StaffQueue.payouts,
      StaffQueue.refunds,
    });
  });

  for (final role in [null, 'creator', 'archivist']) {
    test('role $role is none and never calls a staff route', () async {
      serve(role);
      expect(await resolve(), const BackOfficeNone(uid: 'u-me'));
      expect(api.calls, [_rolePath]);
    });
  }

  for (final role in BackOfficeRole.values) {
    test('${role.name} with a step-up due is locked, nothing read', () async {
      serve(role.name, step: true);
      expect(await resolve(), BackOfficeLocked(uid: 'u-me', role: role));
      expect(api.calls, [_rolePath]);
    });

    test('${role.name} in a valid session is open for 12 hours', () async {
      serve(role.name);
      expect(await resolve(), open(role));
      expect(api.calls, [_rolePath, _mePath]);
    });
  }

  test('without a second factor it is set up on the web', () async {
    serve('support', step: true, enrolled: false);
    expect(
      await resolve(),
      const BackOfficeLocked(
        uid: 'u-me',
        role: BackOfficeRole.support,
        enrolOnWeb: true,
      ),
    );
  });

  test('one second before 12 hours is open, at 12 hours locked', () async {
    serve('support');
    now = _signedInAt.add(const Duration(hours: 12, seconds: -1));
    expect(await resolve(), open(BackOfficeRole.support));
    now = _signedInAt.add(const Duration(hours: 12));
    expect(
      await resolve(container()),
      const BackOfficeLocked(uid: 'u-me', role: BackOfficeRole.support),
    );
  });

  test('the role of the session wins over the earlier answer', () async {
    serve('admin');
    api.routes[_mePath] = (_) => (200, sessionJson('support'));
    expect(await resolve(), open(BackOfficeRole.support));
    api.routes[_mePath] = (_) => (200, sessionJson(null));
    expect(await resolve(container()), const BackOfficeNone(uid: 'u-me'));
  });

  test('errors of the role route', () async {
    api.routes[_rolePath] = (_) => throw http.ClientException('down');
    expect(await resolve(), const BackOfficeUnavailable(uid: 'u-me'));
    api.routes[_rolePath] = (_) => (503, apiError('unavailable'));
    expect(
      await resolve(container()),
      const BackOfficeUnavailable(uid: 'u-me'),
    );
    api.routes[_rolePath] = (_) => (401, apiError('unauthenticated'));
    expect(await resolve(container()), const BackOfficeNone(uid: 'u-me'));
    api.routes.remove(_rolePath);
    expect(await resolve(container()), const BackOfficeNone(uid: 'u-me'));
    expect(api.calls, isNot(contains(_mePath)));
  });

  test('errors of the session route', () async {
    serve('finance');
    Future<BackOfficeAccess> answer(int status, Object? body) {
      api.routes[_mePath] = (_) => (status, body);
      return resolve(container());
    }

    const locked = BackOfficeLocked(uid: 'u-me', role: BackOfficeRole.finance);
    const down = BackOfficeUnavailable(uid: 'u-me');
    expect(await answer(401, apiError('unauthenticated')), locked);
    expect(await answer(403, apiError('mfa_required')), locked);
    expect(
      await answer(403, apiError('staff_forbidden')),
      const BackOfficeNone(uid: 'u-me'),
    );
    expect(await answer(500, apiError('internal')), down);
    expect(await answer(200, {'uid': 'u-me'}), down);
    expect(await answer(200, sessionJson('finance', uid: 'u-other')), down);
  });

  test('both providers together ask for the role once; the offline copy of '
      'the collector is not used here', () async {
    serve('admin');
    final c = container();
    c.listen(staffAccessProvider, (_, _) {});
    expect(await resolve(c), open(BackOfficeRole.admin));
    expect((await c.read(staffAccessProvider.future)).isAdmin, isTrue);
    expect(api.calls.where((e) => e == _rolePath), hasLength(1));
    expect(prefs.values, hasLength(1));

    // Offline next time: S29 opens from its copy, the back office does not.
    api.routes[_rolePath] = (_) => throw http.ClientException('down');
    final later = container();
    later.listen(staffAccessProvider, (_, _) {});
    expect(await resolve(later), const BackOfficeUnavailable(uid: 'u-me'));
    expect((await later.read(staffAccessProvider.future)).fromCache, isTrue);
  });

  test('a back-office role is never written to the device', () async {
    serve('support');
    final c = container();
    c.listen(staffAccessProvider, (_, _) {});
    await resolve(c);
    await c.read(staffAccessProvider.future);
    expect(prefs.values, isEmpty);
  });

  test('signed out or with the slice off: none without a request', () async {
    serve('admin');
    expect(await resolve(container(enabled: false)), const BackOfficeNone());
    await auth.signOut();
    expect(await resolve(container()), const BackOfficeNone());
    expect(api.calls, isEmpty);
  });

  test('another account never sees the answer of the previous one', () async {
    serve('admin');
    final c = container();
    expect(await resolve(c), open(BackOfficeRole.admin));

    BackOfficeAccess? seen() => backOfficeAccessFor(
      c.read(backOfficeAccessProvider),
      c.read(authStateProvider).value?.uid,
    );
    expect(seen(), open(BackOfficeRole.admin));

    serve(null);
    // Every state the switch goes through, as the new user would read it.
    const newUid = 'fake-1';
    final states = <BackOfficeAccess?>[];
    c.listen(backOfficeAccessProvider, (_, next) {
      states.add(backOfficeAccessFor(next, newUid));
    });
    final other = await auth.registerWithEmail('b@x.vn', 'password1', 'B');
    expect(other.uid, newUid);
    await pumpEventQueue();
    expect(states, [null, const BackOfficeNone(uid: newUid)]);
    expect(seen(), const BackOfficeNone(uid: newUid));
    expect(api.calls.where((e) => e == _mePath), hasLength(1));

    await auth.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(seen(), const BackOfficeNone());
  });

  group('while open', () {
    late WidgetRef captured;
    final shown = <String>[];

    Future<void> pump(WidgetTester tester) async {
      shown.clear();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container(),
          child: Consumer(
            builder: (context, ref, _) {
              captured = ref;
              final value = ref.watch(backOfficeAccessProvider).value;
              shown.add('${value.runtimeType}');
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('locks by itself when the 12 hours end', (tester) async {
      serve('support');
      await pump(tester);
      expect(shown.last, 'BackOfficeOpen');
      now = _signedInAt.add(const Duration(hours: 12));
      await tester.pump(const Duration(hours: 10, minutes: 59));
      expect(shown.last, 'BackOfficeOpen');
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(shown.last, 'BackOfficeLocked');
      expect(api.calls, [_rolePath, _mePath]);
    });

    testWidgets('locks on return from the background', (tester) async {
      serve('support');
      await pump(tester);
      final binding = tester.binding;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      // The clock moved on while no timer ran.
      now = _signedInAt.add(const Duration(hours: 13));
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump();
      expect(shown.last, 'BackOfficeLocked');
    });

    testWidgets('a refresh after the step-up opens it again', (tester) async {
      serve('support', step: true);
      await pump(tester);
      expect(shown.last, 'BackOfficeLocked');
      serve('support');
      unawaited(refreshBackOfficeAccess(captured));
      await tester.pumpAndSettle();
      expect(shown.last, 'BackOfficeOpen');
      expect(api.calls, [_rolePath, _rolePath, _mePath]);
    });
  });
}
