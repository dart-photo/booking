import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

import '../../../data/http/mock_api.dart';
import '../../../support/screen_host.dart';

class _Shield implements SecureScreen {
  int holders = 0;
  bool wentOff = false;

  @override
  Future<void> acquire() async => holders++;
  @override
  Future<void> release() async {
    if (--holders == 0) wentOff = true;
  }
}

void main() {
  late MockApi api;
  late _Shield shield;
  late ValueNotifier<Object?> error;
  late Widget body;
  String? role;

  setUp(() {
    role = 'support';
    shield = _Shield();
    error = ValueNotifier(null);
    body = const Text('khách A');
    api = MockApi({
      'GET /v1/me/staff-role': (_) =>
          (200, {'role': role, 'mfaEnrolled': true, 'stepUpRequired': false}),
      'GET /v1/staff/me': (_) => (
        200,
        {
          'uid': 'u1',
          'displayName': null,
          'role': role,
          'authTime': '2026-12-27T08:00:00.000Z',
        },
      ),
    });
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<GoRouter> pump(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '/internal/staff',
          builder: (_, _) => StaffGate(
            builder: (_) => ValueListenableBuilder(
              valueListenable: error,
              builder: (_, e, _) => StaffScaffold(
                code: ScreenCodes.staffHome,
                title: 'Hộp thư',
                error: e,
                body: body,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          apiClientProvider.overrideWithValue(api.api()),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(initialUser: const AuthUser(uid: 'u1')),
          ),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 27, 9)),
          secureScreenProvider.overrideWithValue(shield),
        ],
      ),
    );
    await settle(tester);
    return router;
  }

  final internal = find.text('khách A');
  final locked = find.byKey(const Key('staff-locked'));

  testWidgets('shielded on the internal screen only', (tester) async {
    final router = await pump(tester);
    expect(shield.holders, 0, reason: 'a customer screen may be captured');

    router.go('/internal/staff');
    await settle(tester);
    expect(internal, findsOneWidget);
    expect(shield.holders, 1);

    router.go('/profile');
    await settle(tester);
    expect(shield.holders, 0);
  });

  for (final refused in const [
    ApiException(403, 'mfa_required'),
    ApiException(401, 'unauthenticated'),
  ]) {
    testWidgets('$refused locks at once, without asking the server', (
      tester,
    ) async {
      final router = await pump(tester);
      router.go('/internal/staff');
      await settle(tester);
      final before = api.calls.length;

      error.value = refused;
      await tester.pump();
      await tester.pump();
      expect(internal, findsNothing);
      expect(locked, findsOneWidget);
      expect(api.calls, hasLength(before));
      // The lock screen is shielded too, with no gap on the way.
      expect(shield.holders, 1);
      expect(shield.wentOff, isFalse);
    });
  }

  testWidgets('staff_forbidden with the role gone goes to Hồ sơ', (
    tester,
  ) async {
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    role = null;
    error.value = const ApiException(403, 'staff_forbidden');
    await settle(tester);
    expect(find.text('profile'), findsOneWidget);
    expect(internal, findsNothing);
  });

  testWidgets('staff_forbidden with the role kept stays; one error is asked '
      'about once', (tester) async {
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    final before = api.calls.length;
    error.value = const ApiException(403, 'staff_forbidden');
    await settle(tester);
    expect(internal, findsOneWidget);
    expect(api.calls.skip(before), [
      'GET /v1/me/staff-role',
      'GET /v1/staff/me',
    ]);
  });

  testWidgets('offline shows the banner and keeps the screen', (tester) async {
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    expect(find.byType(OfflineBanner), findsNothing);
    error.value = const ApiException(0, ApiException.network);
    await settle(tester);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsOneWidget);
    expect(internal, findsOneWidget);
    error.value = null;
    await settle(tester);
    expect(find.byType(OfflineBanner), findsNothing);
  });

  testWidgets('a refused image locks the back office too', (tester) async {
    api.routes['POST /v1/staff/platform/file-urls'] = (_) =>
        (403, apiError('mfa_required'));
    body = const EphemeralImage(
      kind: StaffFileKind.awardProof,
      entityId: 'a1',
      fileId: 'f1',
      semanticLabel: 'Minh chứng 1',
    );
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    expect(locked, findsOneWidget);
  });

  testWidgets('handleStaffFailure tells the caller what is left', (
    tester,
  ) async {
    late WidgetRef ref;
    body = Consumer(
      builder: (_, r, _) {
        ref = r;
        return const Text('khách A');
      },
    );
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);

    Future<StaffFailure> handle(Object e) async {
      late StaffFailure failure;
      handleStaffFailure(ref, e).then((f) => failure = f).ignore();
      await settle(tester);
      return failure;
    }

    const forbidden = ApiException(403, 'staff_forbidden');
    expect(
      await handle(const ApiException(409, 'conflict')),
      StaffFailure.handledElsewhere,
    );
    expect(await handle(forbidden), StaffFailure.forbidden);
    role = null;
    expect(await handle(forbidden), StaffFailure.lostRole);
  });
}
