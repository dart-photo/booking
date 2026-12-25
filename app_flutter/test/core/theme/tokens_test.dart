import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/theme/tokens.g.dart';

void main() {
  test('semantic colors resolve primitive references', () {
    // Light primary is the dark olive: small accent text stays >= 4.5:1.
    expect(AppColors.primary, const Color(0xFF3E5522));
    expect(AppColors.background, const Color(0xFFF7F6F2));
    expect(AppColors.overlay, const Color(0x6A000000));
  });
  test('dark overrides differ from light and fall back when absent', () {
    expect(AppColorsDark.background, const Color(0xFF031A0D));
    expect(AppColorsDark.destructive, AppColors.destructive);
  });
  test('the main action is brand orange with forest text in both themes', () {
    expect(AppColors.ctaStart, const Color(0xFFFFAD33));
    expect(AppColors.ctaEnd, const Color(0xFFFF9900));
    expect(AppColors.ctaLightStart, AppColors.ctaStart);
    expect(AppColors.ctaLightEnd, AppColors.ctaEnd);
    expect(AppColors.ctaForeground, const Color(0xFF003300));
  });
  test('small accent text is primary; brand olive stays for fills and large text', () {
    expect(AppColors.accentText, AppColors.primary);
    expect(AppColorsDark.accentText, AppColorsDark.primary);
    expect(AppColorsDark.accent, AppColorsDark.primary);
    expect(AppColorsDark.accent, const Color(0xFF00CC99));
    expect(AppColorsDark.accentForeground, const Color(0xFF003300));
    expect(AppColorsDark.accentSoft, const Color(0xFF003D2E));
    expect(AppColors.accent, const Color(0xFF597931));
    expect(AppColors.accentForeground, const Color(0xFFFFFFFF));
    expect(AppColors.accentSoft, const Color(0xFFF4F7EF));
    expect(AppColors.foregroundMuted, const Color(0xFF6E6B66));
    expect(AppColors.canvasTop, const Color(0xFFFBFAF7));
    expect(AppColors.canvasBottom, const Color(0xFFF2F1EC));
    expect(AppColorsDark.canvasTop, const Color(0xFF06200F));
    expect(AppColorsDark.canvasBottom, const Color(0xFF031A0D));
  });
  test('accent meets 4.5:1 on surface in both themes', () {
    double lum(Color c) {
      double ch(double v) => v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double ratio(Color a, Color b) {
      final l1 = lum(a), l2 = lum(b);
      return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
    }

    expect(
      ratio(AppColorsDark.accent, AppColorsDark.surface),
      greaterThan(4.5),
    );
    expect(ratio(AppColors.accent, AppColors.surface), greaterThan(4.5));
  });
  test('spacing is a 4dp grid', () {
    expect(AppSpace.s1, 4);
    expect(AppSpace.s4, 16);
    expect(AppSpace.s16, 64);
  });
  test('fonts and radius', () {
    expect(AppFonts.display, 'Fraunces');
    expect(AppRadius.md, 8);
    expect(AppText.base, 14);
  });
}
