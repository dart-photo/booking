import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/app.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/photographer_profile/photographer_profile_screen.dart';
import 'package:photobooking/l10n/app_localizations_vi.dart';

import 'discovery_world.dart';

/// The app root as `main.dart` builds it (router, themes), on the fakes of
/// [DiscoveryWorld]: a signed-in customer, no network, no Firebase.
class _SmokeRoot extends ConsumerWidget {
  const _SmokeRoot();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MyApp(
    router: ref.watch(routerProvider),
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
  );
}

/// Platform-neutral smoke test of the whole app on fakes. Shared by
/// `integration_test/app_smoke_test.dart` (iOS Simulator, Android device) and
/// `test/app/app_smoke_test.dart` (the CI test host).
void appSmokeTests() {
  testWidgets('a signed-in customer reaches every tab and a photographer', (
    tester,
  ) async {
    final w = DiscoveryWorld();
    await w.init();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: w.overrides,
    );
    addTearDown(container.dispose);
    String path() => container
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const _SmokeRoot(),
      ),
    );
    await tester.pumpAndSettle();
    expect(path(), AppTab.home.path);

    final l = AppLocalizationsVi();
    final bar = find.byType(NavigationBar);
    expect(bar, findsOneWidget);
    for (final spec in tabsFor(UserRole.customer).reversed) {
      await tester.tap(
        find.descendant(of: bar, matching: find.text(spec.label(l))),
      );
      await tester.pumpAndSettle();
      expect(path(), spec.tab.path, reason: spec.labelKey);
      expect(tester.takeException(), isNull, reason: spec.labelKey);
    }

    // Home's feed: the author of the newest post opens that photographer's
    // profile, and Back returns home.
    expect(path(), AppTab.home.path);
    final author = find.byKey(const Key('author-a'));
    await tester.ensureVisible(author);
    await tester.pumpAndSettle();
    await tester.tap(author);
    await tester.pumpAndSettle();
    expect(find.byType(PhotographerProfileScreen), findsOneWidget);
    // material_ui's BackButton, which tester.pageBack() does not know.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(path(), AppTab.home.path);
  });
}
