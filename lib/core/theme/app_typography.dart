import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Type scale for Aurenda. Sora carries the editorial voice — large, tight
/// headlines like a streaming title card — and Inter keeps dense functional
/// text legible. Hierarchy comes from size and colour; weights stay between
/// 400 and 600 so nothing shouts.
abstract final class AppTypography {
  static const String displayFamily = 'Sora';
  static const String bodyFamily = 'Inter';

  static const TextStyle brandMark = TextStyle(
    fontFamily: displayFamily,
    fontSize: 19,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    height: 1,
    color: AppColors.textPrimary,
  );

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 44,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.4,
      height: 1.04,
      color: AppColors.textPrimary,
    ),
    displayMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 34,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.9,
      height: 1.08,
      color: AppColors.textPrimary,
    ),
    displaySmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 29,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.7,
      height: 1.1,
      color: AppColors.textPrimary,
    ),
    headlineLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      height: 1.16,
      color: AppColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.2,
      color: AppColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.26,
      color: AppColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.3,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.35,
      color: AppColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.35,
      color: AppColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      height: 1.45,
      color: AppColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      height: 1.45,
      color: AppColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      height: 1.4,
      color: AppColors.textMuted,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      height: 1.2,
      color: AppColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.9,
      height: 1.2,
      color: AppColors.textMuted,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 10,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.1,
      height: 1.2,
      color: AppColors.textMuted,
    ),
  );
}
