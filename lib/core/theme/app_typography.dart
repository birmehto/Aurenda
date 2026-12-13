import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Type scale for Aurenda. Sora carries the brand voice and large headlines;
/// Inter keeps dense, functional text legible. Hierarchy comes from size and
/// colour, so weights stay between 400 and 600.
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
      fontSize: 38,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.9,
      height: 1.06,
      color: AppColors.textPrimary,
    ),
    displayMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 30,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.6,
      height: 1.1,
      color: AppColors.textPrimary,
    ),
    displaySmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 26,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      height: 1.14,
      color: AppColors.textPrimary,
    ),
    headlineLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 22,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.18,
      color: AppColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 19,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.22,
      color: AppColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.25,
      color: AppColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 15.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.3,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.35,
      color: AppColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
      height: 1.35,
      color: AppColors.textSecondary,
    ),
    bodyLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.5,
      color: AppColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.5,
      color: AppColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.45,
      color: AppColors.textMuted,
    ),
    labelLarge: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.2,
      color: AppColors.textPrimary,
    ),
    labelMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      height: 1.2,
      color: AppColors.textSecondary,
    ),
    labelSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 10.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
      height: 1.2,
      color: AppColors.textMuted,
    ),
  );
}
