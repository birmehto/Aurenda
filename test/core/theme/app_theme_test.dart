import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:airlit/core/theme/app_colors.dart';
import 'package:airlit/core/theme/app_palette.dart';
import 'package:airlit/core/theme/app_theme.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('AppTheme.dark and AppTheme.light default to Airlit coral palette', () {
    final dark = AppTheme.dark();
    final light = AppTheme.light();

    expect(dark.extension<AppPaletteTheme>()?.palette, AppPalette.coral);
    expect(dark.extension<AirlitColors>(), AirlitColors.dark);
    expect(dark.colorScheme.primary, AppPalette.coral.darkButton);
    expect(dark.colorScheme.secondary, AppPalette.coral.darkAccent);

    expect(light.extension<AppPaletteTheme>()?.palette, AppPalette.coral);
    expect(light.extension<AirlitColors>(), AirlitColors.light);
    expect(light.colorScheme.primary, AppPalette.coral.lightButton);
    expect(light.colorScheme.secondary, AppPalette.coral.lightAccent);
  });

  test(
    'dark text tokens satisfy WCAG 2.2 AA contrast across dark surfaces',
    () {
      const c = AirlitColors.dark;
      final surfaces = [
        c.background,
        c.surface,
        c.surfaceElevated,
        c.surfaceHigh,
      ];
      for (final surface in surfaces) {
        expect(
          _contrastRatio(c.textPrimary, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(c.textSecondary, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(_contrastRatio(c.textMuted, surface), greaterThanOrEqualTo(4.5));
      }
    },
  );

  test(
    'light text tokens satisfy WCAG 2.2 AA contrast across light surfaces',
    () {
      const c = AirlitColors.light;
      final surfaces = [
        c.background,
        c.surface,
        c.surfaceElevated,
        c.surfaceHigh,
      ];
      for (final surface in surfaces) {
        expect(
          _contrastRatio(c.textPrimary, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(c.textSecondary, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(_contrastRatio(c.textMuted, surface), greaterThanOrEqualTo(4.5));
      }
    },
  );

  test(
    'all accent palettes satisfy WCAG AA contrast in dark and light modes',
    () {
      for (final palette in AppPalette.values) {
        expect(
          _contrastRatio(palette.onButton, palette.darkButton),
          greaterThanOrEqualTo(4.5),
          reason: '${palette.label} dark button fill',
        );
        expect(
          _contrastRatio(palette.onButton, palette.lightButton),
          greaterThanOrEqualTo(4.5),
          reason: '${palette.label} light button fill',
        );
        expect(
          _contrastRatio(palette.darkAccent, AirlitColors.dark.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${palette.label} accent on dark surface',
        );
        expect(
          _contrastRatio(palette.lightAccent, AirlitColors.light.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${palette.label} accent on light surface',
        );
      }
    },
  );
}
