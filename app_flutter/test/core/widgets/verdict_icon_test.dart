import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';

import 'widget_host.dart';

SvgPicture _svg(WidgetTester tester) =>
    tester.widget<SvgPicture>(find.byType(SvgPicture));

ColorFilter _mode(Color c) => ColorFilter.mode(c, BlendMode.srcIn);

void main() {
  testWidgets('draws the tomato asset in the tomato token, size 16', (
    tester,
  ) async {
    await tester.pumpWidget(
      hostWidget(
        const VerdictIcon(VerdictKind.tomato),
        brightness: Brightness.light,
      ),
    );
    final svg = _svg(tester);
    expect(svg.width, 16);
    expect(svg.height, 16);
    expect(svg.colorFilter, _mode(AppColors.tomato));
  });

  testWidgets('the full-colour pictures take no tint', (tester) async {
    for (final (kind, art) in [
      (VerdictKind.brick, VerdictArt.line),
      for (final k in VerdictKind.values) ...[
        (k, VerdictArt.object),
        (k, VerdictArt.mascot),
      ],
    ]) {
      await tester.pumpWidget(
        hostWidget(VerdictIcon(kind, size: 24, color: Colors.grey, art: art)),
      );
      expect(_svg(tester).width, 24);
      expect(_svg(tester).colorFilter, isNull, reason: '$kind $art');
    }
  });

  testWidgets('every kind and art has its own bundled picture', (tester) async {
    final assets = <String>{};
    for (final kind in VerdictKind.values) {
      for (final art in VerdictArt.values) {
        await tester.pumpWidget(hostWidget(VerdictIcon(kind, art: art)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        assets.add((_svg(tester).bytesLoader as SvgAssetLoader).assetName);
      }
    }
    // The brick has no outline: its line and object are the same file.
    expect(assets, hasLength(5));
  });

  testWidgets('uses the dark tokens on the dark theme', (tester) async {
    await tester.pumpWidget(hostWidget(const VerdictIcon(VerdictKind.tomato)));
    expect(_svg(tester).colorFilter, _mode(AppColorsDark.tomato));
  });

  testWidgets('an explicit colour wins', (tester) async {
    await tester.pumpWidget(
      hostWidget(
        const VerdictIcon(VerdictKind.tomato, color: Color(0xFF123456)),
      ),
    );
    expect(_svg(tester).colorFilter, _mode(const Color(0xFF123456)));
  });

  testWidgets('is decorative: no semantics node of its own', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(hostWidget(const VerdictIcon(VerdictKind.tomato)));
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });
}
