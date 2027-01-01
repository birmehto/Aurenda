import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Restrained broadcast typography scale.
///
/// `Sora` is reserved for brand/display headlines and digit tuning.
/// `Inter` handles dense functional lists, channel names, and controls with
/// tabular numerals for aligned numbers, counts, and clocks.
abstract final class AppTypography {
  static const String displayFamily = 'Sora';
  static const String bodyFamily = 'Inter';

  static TextStyle brandMark(Color color) => TextStyle(
    fontFamily: displayFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.0,
    color: color,
  );

  static TextTheme textTheme(AirlitColors colors) => TextTheme(
    displayLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 32,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.9,
      height: 1.08,
      color: colors.textPrimary,
    ),
    displayMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 28,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.7,
      height: 1.12,
      color: colors.textPrimary,
    ),
    displaySmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
      height: 1.16,
      color: colors.textPrimary,
    ),
    headlineLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1.2,
      color: colors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.24,
      color: colors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.28,
      color: colors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.3,
      color: colors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.32,
      color: colors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.32,
      color: colors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.44,
      color: colors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.42,
      color: colors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.38,
      color: colors.textMuted,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.2,
      color: colors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
      height: 1.2,
      color: colors.textMuted,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      height: 1.2,
      color: colors.textMuted,
    ),
  );
}
