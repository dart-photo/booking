import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/viewpoints/internal/capture_screen.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import '../support/fake_viewpoints_repository.dart';
import '../support/viewpoints_world.dart';

/// The staff role answers only when the test opens the gate.
class _SlowStaff extends FakeStaffViewpointsRepository {
  _SlowStaff(MyStaffRole role) : super(myRole: role);
  var gate = Completer<void>();

  @override
  Future<MyStaffRole> myStaffRole() async {
    await gate.future;
    return super.myStaffRole();
  }
}

class _Refresh extends ChangeNotifier {
  void poke() => notifyListeners();
}

final _testRouter = Provider<GoRouter>((ref) {
  // Like RouterNotifier: redirect again when the role arrives.
  final refresh = _Refresh();
  ref.onDispose(refresh.dispose);
  ref.listen(staffAccessProvider, (_, _) => refresh.poke());
  return GoRouter(
    initialLocation: '/start',
    refreshListenable: refresh,
    routes: [
      GoRoute(path: '/start', builder: (_, _) => const Text('start')),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      ...internalViewpointRoutes(ref),
    ],
  );
});

void main() {
  late ViewpointsWorld lastWorld;

  Future<(GoRouter, _SlowStaff)> pump(
    WidgetTester tester,
    MyStaffRole role,
  ) async {
    final staff = _SlowStaff(role);
    final world = lastWorld = ViewpointsWorld();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        viewpointsEnabledProvider.overrideWithValue(true),
        staffViewpointsRepositoryProvider.overrideWithValue(staff),
        ...world.authOverrides,
        locationRepositoryProvider.overrideWithValue(world.location),
        compassProvider.overrideWithValue(FakeCompass()),
      ],
    );
    addTearDown(container.dispose);
    // The app watches its router; a paused one would not follow the role.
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
    await tester.pump();
    return (router, staff);
  }

  const customer = MyStaffRole(
    role: null,
    mfaEnrolled: false,
    stepUpRequired: false,
  );

  for (final path in [
    '/internal/viewpoints',
    '/internal/viewpoints/new',
    '/internal/viewpoints/vp1/edit',
    '/internal/viewpoints/vp1/review',
  ]) {
    testWidgets('a customer deep-linking to $path while the role loads builds '
        'no internal screen and calls no staff route', (tester) async {
      final (router, staff) = await pump(tester, customer);
      router.go(path);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('internal-wait')), findsOneWidget);
      expect(find.byType(SignatureLoader), findsOneWidget);
      expect(find.byKey(const Key('internal-placeholder')), findsNothing);
      expect(staff.calls.where((c) => c.contains('/v1/staff')), isEmpty);

      staff.gate.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('home'), findsOneWidget);
      expect(find.byKey(const Key('internal-placeholder')), findsNothing);
      expect(staff.calls, ['GET /v1/me/staff-role']);
    });
  }

  testWidgets('a creator reaches the screen after the wait; the review route '
      'sends them to the list', (tester) async {
    final (router, staff) = await pump(
      tester,
      const MyStaffRole(
        role: 'creator',
        mfaEnrolled: true,
        stepUpRequired: false,
      ),
    );
    router.go('/internal/viewpoints/new');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('internal-wait')), findsOneWidget);
    staff.gate.complete();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // S29.09 opened outside a spot starts with the spot picker.
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('Chọn điểm chụp'), findsOneWidget);
    router.go('/internal/viewpoints/vp1/review');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      router.routeInformationProvider.value.uri.path,
      '/internal/viewpoints',
    );
  });

  testWidgets('after an account switch the previous user\'s role is not '
      'trusted while the new answer loads', (tester) async {
    final (router, staff) = await pump(
      tester,
      const MyStaffRole(
        role: 'creator',
        mfaEnrolled: true,
        stepUpRequired: false,
      ),
    );
    staff.gate.complete();
    router.go('/internal/viewpoints/new');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CaptureScreen), findsOneWidget);
    router.go('/start');
    await tester.pump(const Duration(milliseconds: 100));

    // Another account signs in; its role answer is still on the way.
    staff
      ..gate = Completer<void>()
      ..uid = 'fake-1'
      ..myRole = customer;
    await tester.runAsync(
      () => lastWorld.auth.registerWithEmail('b@x.vn', 'password1', 'B'),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    router.go('/internal/viewpoints/new');
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CaptureScreen), findsNothing);
    expect(find.byKey(const Key('internal-wait')), findsOneWidget);

    staff.gate.complete();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(CaptureScreen), findsNothing);
  });
}
