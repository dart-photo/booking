// test/core/widgets/money_breakdown_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/core/widgets/app_skeleton.dart';
import 'package:photobooking/core/widgets/money_breakdown.dart';

import 'widget_host.dart';

const _sampleLines = [
  MoneyLine(label: 'Gói Chân dung 2 giờ', vnd: 1500000),
  MoneyLine(
    label: 'Thanh toán 100%',
    vnd: 1500000,
    style: MoneyLineStyle.strong,
  ),
  MoneyLine(
    label: 'Đã gồm thuế',
    vnd: 136364,
    style: MoneyLineStyle.muted,
  ),
];

void main() {
  testWidgets(
    'formats with formatMoney, strong row bold, muted row secondary, numbers tabular',
    (tester) async {
      await tester.pumpWidget(
        hostWidget(const MoneyBreakdown(lines: _sampleLines)),
      );

      // The package line and the strong "Thanh toán 100%" row show the same price.
      expect(find.text('1.500.000₫'), findsNWidgets(2));
      expect(find.text('136.364₫'), findsOneWidget);

      // Strong line has bold font weight
      final strongText = tester.widget<Text>(find.text('1.500.000₫').last);
      expect(
        strongText.style?.fontWeight,
        anyOf(FontWeight.bold, FontWeight.w700, FontWeight.w600),
      );

      // Numbers have tabular figures
      final normalNum = tester.widget<Text>(find.text('1.500.000₫').first);
      expect(
        normalNum.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      // Muted label has muted/secondary color
      final mutedLabel = tester.widget<Text>(
        find.text('Đã gồm thuế'),
      );
      expect(
        mutedLabel.style?.color,
        anyOf(
          AppColorsDark.foregroundSecondary,
          AppColorsDark.foregroundMuted,
          AppColors.foregroundSecondary,
          AppColors.foregroundMuted,
        ),
      );
    },
  );

  testWidgets('a negative line reads "−150.000₫" with a real minus, and "trừ" '
      'for a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    const line = MoneyLine(label: 'Giảm giá đóng góp điểm chụp', vnd: -150000);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        hostWidget(
          const MoneyBreakdown(lines: [..._sampleLines, line]),
          width: 320,
          textScale: 1.3,
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle(); // the theme change animates
      expect(tester.takeException(), isNull);
      expect(find.text('\u2212150.000₫'), findsOneWidget);
      expect(find.bySemanticsLabel('trừ 150.000₫'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('\u2212150.000₫')).style?.color,
        brightness == Brightness.dark
            ? AppColorsDark.freeInk
            : AppColors.freeInk,
      );
    }
    handle.dispose();
  });

  testWidgets('renders cleanly at 320dp and 1.3x text in dark and light', (
    tester,
  ) async {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      await tester.pumpWidget(
        hostWidget(
          const MoneyBreakdown(lines: _sampleLines),
          width: 320,
          textScale: 1.3,
          brightness: brightness,
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('skeleton has same size as real widget at 390 and 320 dp', (
    tester,
  ) async {
    for (final width in [390.0, 320.0]) {
      await tester.pumpWidget(
        hostWidget(const MoneyBreakdown(lines: _sampleLines), width: width),
      );
      final realSize = tester.getSize(find.byType(MoneyBreakdown));

      await tester.pumpWidget(
        hostWidget(
          AppSkeletonScope(child: MoneyBreakdown.skeleton(lines: 3)),
          width: width,
        ),
      );
      final skeletonSize = tester.getSize(
        find.byWidgetPredicate(
          (w) => w.key == const ValueKey('money_breakdown_skeleton'),
        ),
      );

      expect(skeletonSize.width, realSize.width);
      expect(skeletonSize.height, realSize.height);
    }
  });
}
