import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import 'package:photobooking/data/location/fake_area_catalog_repository.dart';
import 'package:photobooking/data/location/fake_place_repository.dart';
import 'package:photobooking/features/explore/location_controller.dart';

import 'photo_scope.dart';

/// The catalogue and place suggestions come from the API (be#66): hosted
/// screens get the in-memory fakes unless a test overrides them itself.
List<Override> _withCatalogue(List<Override> overrides) => [
  areaCatalogRepositoryProvider.overrideWithValue(FakeAreaCatalogRepository()),
  placeRepositoryProvider.overrideWithValue(FakePlaceRepository()),
  ...overrides,
];

/// Hosts a screen the way the app does, with the given provider overrides.
/// `retry` is off so a failing provider does not leave a retry timer running.
Widget screenApp({
  required Widget home,
  List<Override> overrides = const [],
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: _withCatalogue(overrides),
    child: MaterialApp(
      theme: brightness == Brightness.dark
          ? buildDarkTheme()
          : buildLightTheme(),
      locale: const Locale('vi'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: testPhotoScope(child: child!),
      ),
      home: home,
    ),
  );
}

/// Same, for screens that navigate.
Widget screenRouterApp({
  required GoRouter router,
  List<Override> overrides = const [],
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
  bool defaultRetry = false,
  bool disableAnimations = false,
}) {
  return ProviderScope(
    retry: defaultRetry ? null : (_, _) => null,
    overrides: _withCatalogue(overrides),
    child: MaterialApp.router(
      routerConfig: router,
      theme: brightness == Brightness.dark
          ? buildDarkTheme()
          : buildLightTheme(),
      locale: const Locale('vi'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          // Only switches it on: a test may set it through the platform.
          disableAnimations: disableAnimations ? true : null,
        ),
        child: testPhotoScope(child: child!),
      ),
    ),
  );
}
