// test/support/staff_app.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import 'staff_world.dart';

final _router = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile')),
      ),
      ...staffRoutes(ref),
    ],
  );
  ref.onDispose(router.dispose);
  // Like RouterNotifier: redirect again when the access changes.
  ref.listen(backOfficeAccessProvider, (_, _) => router.refresh());
  return router;
});

/// The real S23 routes over [world], opened at [location].
Future<GoRouter> pumpStaffApp(
  WidgetTester tester,
  FakeStaffWorld world,
  String location, {
  double textScale = 1,
  Brightness brightness = Brightness.dark,
  bool showScreenCodes = false,
}) async {
  final container = ProviderContainer(overrides: world.overrides);
  addTearDown(container.dispose);
  final router = container.listen(_router, (_, _) {}).read();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: brightness == Brightness.dark
            ? buildDarkTheme()
            : buildLightTheme(),
        locale: const Locale('vi'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: ScreenCodeScope(visible: showScreenCodes, child: child!),
        ),
      ),
    ),
  );
  router.go(location);
  await FakeStaffWorld.settle(tester);
  await FakeStaffWorld.settle(tester);
  return router;
}
