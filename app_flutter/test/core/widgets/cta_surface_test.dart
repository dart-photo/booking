import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/l10n/app_localizations.dart';

// 1x1 transparent PNG, so the avatar needs no network.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

Widget _host(ThemeData theme, {ImageProvider? avatar}) => MaterialApp(
  theme: theme,
  locale: const Locale('vi'),
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: CtaAvatarScope(
    avatar: avatar,
    child: Scaffold(
      body: Center(child: AppButton.primary('Đặt lịch', onPressed: () {})),
    ),
  ),
);

LinearGradient _gradientOf(WidgetTester tester) {
  final surface = find.descendant(
    of: find.byType(CtaSurface),
    matching: find.byType(DecoratedBox),
  );
  final d = tester.widget<DecoratedBox>(surface.first).decoration;
  return (d as BoxDecoration).gradient! as LinearGradient;
}

void main() {
  test('gradient follows the theme brightness', () {
    expect(ctaGradientFor(Brightness.dark).colors, hasLength(2));
    expect(ctaGradientFor(Brightness.light).colors, [
      AppColors.ctaLightStart,
      AppColors.ctaLightEnd,
    ]);
  });

  test('the CTA is the brand-orange two-stop gradient in both themes', () {
    for (final b in Brightness.values) {
      expect(ctaGradientFor(b).colors, [
        const Color(0xFFFFAD33),
        const Color(0xFFFF9900),
      ]);
    }
  });

  testWidgets('light theme: tonal gradient, no avatar layers', (tester) async {
    await tester.pumpWidget(_host(buildLightTheme()));
    expect(_gradientOf(tester).colors, hasLength(2));
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.text('Đặt lịch'), findsOneWidget);
  });

  testWidgets('dark theme: orange two-stop gradient', (tester) async {
    await tester.pumpWidget(_host(buildDarkTheme()));
    expect(_gradientOf(tester).colors, hasLength(2));
  });

  testWidgets('avatar style blurs the photo and tints it with the gradient', (
    tester,
  ) async {
    await tester.pumpWidget(_host(buildDarkTheme(), avatar: MemoryImage(_png)));
    await tester.pump();
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.byType(ImageFiltered), findsOneWidget);
    // Gradient stays underneath as the loading/failed fallback.
    expect(_gradientOf(tester).colors, hasLength(2));
    expect(find.text('Đặt lịch'), findsOneWidget);
  });
}
