import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static WidgetStateProperty<Color?> _overlay({
    required Color accent,
    required Color hover,
  }) => WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return null;
    if (states.contains(WidgetState.focused)) {
      return accent.withValues(alpha: 0.16);
    }
    if (states.contains(WidgetState.pressed)) {
      return accent.withValues(alpha: 0.12);
    }
    if (states.contains(WidgetState.hovered)) {
      return hover;
    }
    return null;
  });

  static ThemeData dark({AppPalette palette = AppPalette.coral}) => _build(
    brightness: Brightness.dark,
    colors: AirlitColors.dark,
    palette: palette,
  );

  static ThemeData light({AppPalette palette = AppPalette.coral}) => _build(
    brightness: Brightness.light,
    colors: AirlitColors.light,
    palette: palette,
  );

  static ThemeData _build({
    required Brightness brightness,
    required AirlitColors colors,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    final accent = palette.accentFor(brightness);
    final button = palette.buttonFor(brightness);
    final container = palette.containerFor(brightness);
    final onButton = palette.onButton;
    final textTheme = AppTypography.textTheme(colors);
    final hover = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : Colors.black.withValues(alpha: 0.04);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: button,
      onPrimary: onButton,
      primaryContainer: container,
      onPrimaryContainer: accent,
      secondary: accent,
      onSecondary: onButton,
      error: colors.danger,
      onError: Colors.white,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      surfaceContainerLowest: colors.background,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.surfaceElevated,
      surfaceContainerHigh: colors.surfaceHigh,
      surfaceContainerHighest: colors.surfaceHigh,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.borderStrong,
      outlineVariant: colors.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [colors, AppPaletteTheme(palette)],
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      fontFamily: AppTypography.bodyFamily,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: colors.border,
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      iconTheme: IconThemeData(color: colors.textSecondary, size: 20),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
          isDark ? const Color(0x33FFFFFF) : const Color(0x33000000),
        ),
        radius: const Radius.circular(Radii.xs),
        thickness: const WidgetStatePropertyAll(4),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: accent.withValues(alpha: 0.25),
        selectionHandleColor: accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: colors.surfaceHigh,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? colors.surfaceElevated : colors.surface,
        hintStyle: TextStyle(color: colors.textMuted, fontSize: 14),
        labelStyle: TextStyle(color: colors.textSecondary, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.lg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          borderSide: isDark
              ? BorderSide.none
              : BorderSide(color: colors.border.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          borderSide: BorderSide(color: colors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          borderSide: BorderSide(color: colors.danger, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: button,
              foregroundColor: onButton,
              disabledBackgroundColor: colors.surfaceHigh,
              disabledForegroundColor: colors.textMuted,
              elevation: 0,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              textStyle: textTheme.labelLarge,
            ).copyWith(
              overlayColor: _overlay(accent: Colors.white, hover: hover),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: colors.textPrimary,
              side: BorderSide(color: colors.borderStrong),
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              textStyle: textTheme.labelLarge,
            ).copyWith(
              overlayColor: _overlay(accent: accent, hover: hover),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: accent,
              textStyle: textTheme.labelLarge?.copyWith(fontSize: 13.5),
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(
                horizontal: Space.sm,
                vertical: Space.xs,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
            ).copyWith(
              overlayColor: _overlay(accent: accent, hover: hover),
            ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          overlayColor: _overlay(accent: accent, hover: hover),
        ),
      ),
      switchTheme: SwitchThemeData(
        overlayColor: _overlay(accent: accent, hover: hover),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : colors.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? button
              : colors.surfaceHigh,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : colors.borderStrong,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xFF16161D) : colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: isDark
              ? BorderSide(color: Colors.white.withValues(alpha: 0.08))
              : BorderSide.none,
        ),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? colors.surfaceHigh : colors.textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? colors.textPrimary : colors.surface,
        ),
        actionTextColor: isDark ? accent : palette.darkAccent,
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        insetPadding: const EdgeInsets.all(Space.lg),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? colors.surfaceHigh : colors.textPrimary,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: isDark ? Border.all(color: colors.borderStrong) : null,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: isDark ? colors.textPrimary : colors.surface,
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
      hoverColor: hover,
      focusColor: accent.withValues(alpha: 0.16),
    );
  }
}
