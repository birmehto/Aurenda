import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  /// Shared interaction overlay that keeps keyboard focus visible on Material
  /// controls (text buttons, icon buttons, switches) under traditional focus
  /// highlighting.
  static WidgetStateProperty<Color?> _overlay({
    required Color accent,
    Color? pressed,
    Color? hovered,
  }) => WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return null;
    if (states.contains(WidgetState.focused)) {
      return accent.withValues(alpha: 0.2);
    }
    if (states.contains(WidgetState.pressed)) {
      return pressed ?? accent.withValues(alpha: 0.16);
    }
    if (states.contains(WidgetState.hovered)) {
      return hovered ?? accent.withValues(alpha: 0.08);
    }
    return null;
  });

  static ThemeData dark({AppPalette palette = AppPalette.azure}) {
    final scheme = ColorScheme.dark(
      primary: palette.primary,
      onPrimary: palette.onButton,
      primaryContainer: palette.primaryDeep,
      onPrimaryContainer: palette.primaryBright,
      secondary: palette.button,
      onSecondary: palette.onButton,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceHigh,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderStrong,
      error: AppColors.danger,
      onError: palette.onButton,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      extensions: [AppPaletteTheme(palette)],
      // The animated backdrop paints the canvas; screens stay transparent so
      // the light can travel under every surface.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: AppColors.background,
      fontFamily: AppTypography.bodyFamily,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: AppColors.border,
    );

    return base.copyWith(
      textTheme: AppTypography.textTheme,
      primaryTextTheme: AppTypography.textTheme,
      iconTheme: const IconThemeData(color: AppColors.textSecondary, size: 20),
      cardTheme: CardThemeData(
        color: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: const WidgetStatePropertyAll(Color(0x33FFFFFF)),
        radius: const Radius.circular(Radii.pill),
        thickness: const WidgetStatePropertyAll(4),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.primary,
        selectionColor: palette.primary.withValues(alpha: 0.28),
        selectionHandleColor: palette.primary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primaryBright,
        linearTrackColor: const Color(0x1FFFFFFF),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceHigh,
        hintStyle: const TextStyle(color: AppColors.textFaint, fontSize: 14),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: palette.button,
              foregroundColor: palette.onButton,
              disabledBackgroundColor: AppColors.surfaceHigh,
              disabledForegroundColor: AppColors.textMuted,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.xl,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              textStyle: AppTypography.textTheme.labelLarge?.copyWith(
                fontSize: 13.5,
              ),
            ).copyWith(
              overlayColor: _overlay(
                accent: Colors.white,
                pressed: Colors.white.withValues(alpha: 0.12),
                hovered: Colors.white.withValues(alpha: 0.06),
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.borderStrong),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.xl,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              textStyle: AppTypography.textTheme.labelLarge?.copyWith(
                fontSize: 13.5,
              ),
            ).copyWith(
              overlayColor: _overlay(
                accent: palette.primary,
                hovered: Colors.white.withValues(alpha: 0.06),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: palette.primaryBright,
              textStyle: AppTypography.textTheme.labelLarge,
              padding: const EdgeInsets.symmetric(
                horizontal: Space.md,
                vertical: Space.sm,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
            ).copyWith(
              overlayColor: _overlay(
                accent: palette.primary,
                hovered: Colors.white.withValues(alpha: 0.06),
              ),
            ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          overlayColor: _overlay(
            accent: palette.primary,
            hovered: Colors.white.withValues(alpha: 0.06),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        overlayColor: _overlay(
          accent: palette.primary,
          pressed: palette.primary.withValues(alpha: 0.16),
          hovered: Colors.white.withValues(alpha: 0.05),
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.onButton
              : AppColors.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.primary
              : AppColors.surfaceHigh,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.primary,
        inactiveTrackColor: AppColors.surfaceHigh,
        thumbColor: palette.onButton,
        overlayColor: palette.primary.withValues(alpha: 0.16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        titleTextStyle: AppTypography.textTheme.headlineSmall,
        contentTextStyle: AppTypography.textTheme.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: AppTypography.textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          side: const BorderSide(color: AppColors.border),
        ),
        insetPadding: const EdgeInsets.all(Space.lg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(color: AppColors.border),
        ),
        textStyle: AppTypography.textTheme.bodySmall?.copyWith(
          color: AppColors.textPrimary,
        ),
        waitDuration: const Duration(milliseconds: 500),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      splashColor: Colors.transparent,
      hoverColor: Colors.white.withValues(alpha: 0.05),
      focusColor: palette.primary.withValues(alpha: 0.2),
    );
  }
}
