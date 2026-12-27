import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/awards/staff_award_review_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_dispute_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_disputes_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/reports/staff_report_screen.dart';
import 'package:photobooking/features/staff/reports/staff_reports_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import '../data/http/mock_api.dart';

const _rolePath = 'GET /v1/me/staff-role';
const _mePath = 'GET /v1/staff/me';
final _signedInAt = DateTime.utc(2026, 12, 27, 8);

/// Holds every request back until the test opens the gate.
class _GatedTokens implements IdTokenSource {
  final gate = Completer<void>();

  @override
  Future<String?> token({bool forceRefresh = false}) async {
    await gate.future;
    return 't0';
  }
}

class _Refresh extends ChangeNotifier {
  void poke() => notifyListeners();
}

final _testRouter = Provider<GoRouter>((ref) {
  // Like RouterNotifier: redirect again when the access changes.
  final refresh = _Refresh();
  ref.onDispose(refresh.dispose);
  ref.listen(backOfficeAccessProvider, (_, _) => refresh.poke());
  return GoRouter(
    initialLocation: '/profile',
    refreshListenable: refresh,
    routes: [
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile')),
      ),
      ...staffRoutes(ref),
    ],
  );
});

void main() {
  late MockApi api;
  late FakeAuthRepository auth;
  late DateTime now;
  late DateTime signedInAt;

  void serve(String? role, {bool step = false, bool enrolled = true}) {
    api.routes[_rolePath] = (_) =>
        (200, {'role': role, 'mfaEnrolled': enrolled, 'stepUpRequired': step});
    api.routes[_mePath] = (_) => (
      200,
      {
        'uid': 'google-1',
        'email': null,
        'displayName': 'Ngọc Anh',
        'role': role,
        'mfa': true,
        'authTime': signedInAt.toIso8601String(),
        'studioOwner': false,
      },
    );
  }

  setUp(() {
    api = MockApi();
    auth = FakeAuthRepository(initialUser: const AuthUser(uid: 'google-1'));
    signedInAt = _signedInAt;
    now = _signedInAt.add(const Duration(hours: 1));
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<GoRouter> pump(WidgetTester tester, {_GatedTokens? tokens}) async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          tokens == null ? api.api() : api.api(tokens: tokens),
        ),
        authRepositoryProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    final router = container.listen(_testRouter, (_, _) {}).read();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildDarkTheme(),
          locale: const Locale('vi'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    return router;
  }

  String at(GoRouter r) =>
      r.routerDelegate.currentConfiguration.last.matchedLocation;
  final locked = find.byKey(const Key('staff-locked'));
  final wait = find.byKey(const Key('staff-wait'));
  // The inbox is built; the reports still show their placeholder.
  final screen = find.byWidgetPredicate(
    (w) => w is StaffPlaceholderScreen || w is StaffInboxScreen,
  );

  for (final role in [null, 'creator']) {
    for (final path in [
      '/internal/staff',
      '/internal/staff/inbox',
      '/internal/staff/reports/x',
    ]) {
      for (final pushed in [false, true]) {
        testWidgets('role $role ${pushed ? 'pushing' : 'opening'} $path goes '
            'to Hồ sơ: no internal screen, no staff request', (tester) async {
          serve(role);
          final tokens = _GatedTokens();
          final router = await pump(tester, tokens: tokens);
          pushed ? router.push<void>(path) : router.go(path);
          await settle(tester);
          expect(wait, findsOneWidget);
          tokens.gate.complete();
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 1));
            expect(find.byType(StaffScaffold), findsNothing);
          }
          await settle(tester);
          expect(wait, findsNothing);
          expect(at(router), '/profile');
          expect(find.text('profile'), findsOneWidget);
          expect(api.calls, [_rolePath]);
        });
      }
    }
  }

  testWidgets('waits while the access loads, then opens the destination', (
    tester,
  ) async {
    serve('support');
    final tokens = _GatedTokens();
    final router = await pump(tester, tokens: tokens);
    router.go('/internal/staff/awards/x?a=1');
    await settle(tester);
    expect(wait, findsOneWidget);
    expect(find.byType(SignatureLoader), findsOneWidget);
    expect(screen, findsNothing);
    tokens.gate.complete();
    await settle(tester);
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/internal/staff/awards/x?a=1',
    );
    expect(screen, findsOneWidget);
  });

  testWidgets('a pushed destination leaves the wait screen too', (
    tester,
  ) async {
    serve('support');
    final tokens = _GatedTokens();
    final router = await pump(tester, tokens: tokens);
    router.push<void>('/internal/staff/inbox');
    await settle(tester);
    expect(wait, findsOneWidget);
    tokens.gate.complete();
    await settle(tester);
    expect(at(router), '/internal/staff/inbox');
    expect(screen, findsOneWidget);
    router.pop();
    await settle(tester);
    expect(find.text('profile'), findsOneWidget);
  });

  testWidgets('a queue of another role goes to S23.09', (tester) async {
    serve('sales');
    final router = await pump(tester);
    router.go('/internal/staff/payouts');
    await settle(tester);
    expect(at(router), '/internal/staff');
    router.go('/internal/staff/inbox');
    await settle(tester);
    expect(at(router), '/internal/staff/inbox');
  });

  testWidgets('a thread of the inbox opens with its draft', (tester) async {
    serve('support');
    final router = await pump(tester);
    router.push<void>('/internal/staff/inbox/t%2F1', extra: 'Chào bạn');
    await settle(tester);
    final thread = tester.widget<StaffThreadScreen>(
      find.byType(StaffThreadScreen),
    );
    expect((thread.threadId, thread.draft), ('t/1', 'Chào bạn'));
  });

  testWidgets('S23.05: the list, and one report by its whole key', (
    tester,
  ) async {
    serve('support');
    final router = await pump(tester);
    router.go(staffReportsPath);
    await settle(tester);
    expect(find.byType(StaffReportsScreen), findsOneWidget);
    router.go(staffReportPath('message:c1~m/1'));
    await settle(tester);
    expect(
      tester
          .widget<StaffReportScreen>(find.byType(StaffReportScreen))
          .targetKey,
      'message:c1~m/1',
    );
    expect(api.calls.last, 'GET /v1/staff/reports/message%3Ac1~m%2F1');

    serve('finance');
    final other = await pump(tester);
    other.go(staffReportPath('message:c1~m1'));
    await settle(tester);
    expect(at(other), '/internal/staff');
  });

  testWidgets('awards and disputes have their screens', (tester) async {
    serve('support');
    final router = await pump(tester);
    router.go('/internal/staff/awards');
    await settle(tester);
    expect(find.byType(StaffAwardReviewScreen), findsOneWidget);
    router.go('/internal/staff/disputes');
    await settle(tester);
    expect(find.byType(StaffDisputesScreen), findsOneWidget);
    router.go('/internal/staff/disputes/d%2F1');
    await settle(tester);
    expect(
      tester
          .widget<StaffDisputeScreen>(find.byType(StaffDisputeScreen))
          .disputeId,
      'd/1',
    );
  });

  testWidgets('verification papers have no page', (tester) async {
    serve('admin');
    final router = await pump(tester);
    router.go('/internal/staff/verifications');
    await settle(tester);
    expect(at(router), '/internal/staff/verifications');
    router.go('/internal/staff/verifications/v1');
    await settle(tester);
    expect(screen, findsNothing);
  });

  testWidgets('locked: closing the sheet stays; signing in with the code '
      'opens the destination', (tester) async {
    serve('support', step: true);
    auth.totpCode = '123456';
    final router = await pump(tester);
    router.go('/internal/staff/inbox');
    await settle(tester);
    expect(locked, findsOneWidget);
    expect(screen, findsNothing);
    expect(find.text('Xác nhận đó là bạn'), findsOneWidget);
    expect(api.calls, [_rolePath]);

    await tester.tap(find.text('Xác thực để mở'));
    await settle(tester);
    expect(find.byKey(const Key('reauth-go')), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.byKey(const Key('reauth-go')), findsNothing);
    expect(locked, findsOneWidget);
    expect(api.calls, [_rolePath]);

    await tester.tap(find.text('Xác thực để mở'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('reauth-go')));
    await settle(tester);
    serve('support');
    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester);
    expect(auth.reauthentications, 1);
    expect(locked, findsNothing);
    expect(screen, findsOneWidget);
    expect(at(router), '/internal/staff/inbox');
  });

  testWidgets('without a second factor there is no button', (tester) async {
    serve('support', step: true, enrolled: false);
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    expect(
      find.text('Cài xác thực hai lớp trên dashboard trước'),
      findsOneWidget,
    );
    expect(find.byType(AppButton), findsNothing);
    await tester.tap(find.byKey(const Key('staff-back')));
    await settle(tester);
    expect(find.text('profile'), findsOneWidget);
  });

  for (final pushed in [false, true]) {
    testWidgets('at 12 hours a ${pushed ? 'pushed' : 'opened'} screen locks '
        'and its sheet closes', (tester) async {
      serve('support');
      final router = await pump(tester);
      const path = '/internal/staff/inbox';
      pushed ? router.push<void>(path) : router.go(path);
      await settle(tester);
      showAppSheet<void>(
        tester.element(screen),
        builder: (_) => const Text('customer data'),
      ).ignore();
      await settle(tester);
      expect(find.text('customer data'), findsOneWidget);

      now = _signedInAt.add(const Duration(hours: 12));
      await tester.pump(const Duration(hours: 11));
      await settle(tester);
      expect(find.text('customer data'), findsNothing);
      expect(screen, findsNothing);
      expect(locked, findsOneWidget);

      // A new sign-in brings back the same place.
      signedInAt = now;
      await tester.tap(find.text('Xác thực để mở'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('reauth-go')));
      await settle(tester);
      expect(screen, findsOneWidget);
      expect(at(router), path);
    });
  }

  testWidgets('out of reach: a neutral retry, then the destination', (
    tester,
  ) async {
    serve('support');
    final ok = api.routes[_rolePath]!;
    api.routes[_rolePath] = (_) => throw http.ClientException('down');
    final router = await pump(tester);
    router.go('/internal/staff/inbox');
    await settle(tester);
    expect(wait, findsOneWidget);
    expect(find.byType(StaffScaffold), findsNothing);
    api.routes[_rolePath] = ok;
    await tester.tap(find.byKey(const Key('error-retry')));
    await settle(tester);
    expect(at(router), '/internal/staff/inbox');
    expect(screen, findsOneWidget);
  });

  testWidgets('a sign-out closes a pushed screen', (tester) async {
    serve('support');
    final router = await pump(tester);
    router.push<void>('/internal/staff/inbox');
    await settle(tester);
    expect(screen, findsOneWidget);
    await auth.signOut();
    await tester.pump();
    expect(screen, findsNothing);
    await settle(tester);
    expect(at(router), '/profile');
  });

  testWidgets('the lock fits a 200 % text scale on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    serve('support', step: true);
    final router = await pump(tester);
    router.go('/internal/staff');
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(locked, findsOneWidget);
  });

  test('staffReturnPath stays inside the back office', () {
    expect(staffReturnPath('/internal/staff'), '/internal/staff');
    expect(
      staffReturnPath('/internal/staff/inbox?tab=a'),
      '/internal/staff/inbox?tab=a',
    );
    for (final bad in [
      null,
      '/home',
      '/internal/viewpoints',
      '/internal/staff-wait?from=x',
      '/internal/staffx',
      '//evil.test/internal/staff',
      'https://evil.test/internal/staff',
      '/internal/staff/../viewpoints/new',
      '::',
    ]) {
      expect(staffReturnPath(bad), isNull, reason: '$bad');
    }
  });
}
