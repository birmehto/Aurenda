import 'package:material_ui/material_ui.dart';

/// Selectable accent themes for Airlit's dark obsidian canvas.
enum AppPalette {
  coral(
    label: 'Airlit',
    primary: Color(0xFFFE5F41),
    primaryBright: Color(0xFFFF8B73),
    primaryDeep: Color(0xFF3D1A13),
    button: Color(0xFFE84B2E),
    buttonEnd: Color(0xFFFE5F41),
    onButton: Color(0xFFFFFFFF),
    ambientWarm: Color(0xFFFE5F41),
    ambientCool: Color(0xFF3B2230),
  ),
  azure(
    label: 'Azure',
    primary: Color(0xFF4F8EFF),
    primaryBright: Color(0xFF82B4FF),
    primaryDeep: Color(0xFF16305E),
    button: Color(0xFF2563EB),
    buttonEnd: Color(0xFF3B82F6),
    onButton: Color(0xFFF8FAFC),
    ambientWarm: Color(0xFF2563EB),
    ambientCool: Color(0xFF06B6D4),
  ),
  emerald(
    label: 'Emerald',
    primary: Color(0xFF34D399),
    primaryBright: Color(0xFF6EE7B7),
    primaryDeep: Color(0xFF0D382B),
    button: Color(0xFF059669),
    buttonEnd: Color(0xFF10B981),
    onButton: Color(0xFFF8FAFC),
    ambientWarm: Color(0xFF059669),
    ambientCool: Color(0xFF0EA5E9),
  ),
  violet(
    label: 'Violet',
    primary: Color(0xFFA78BFA),
    primaryBright: Color(0xFFC4B5FD),
    primaryDeep: Color(0xFF2B1D52),
    button: Color(0xFF7C3AED),
    buttonEnd: Color(0xFF8B5CF6),
    onButton: Color(0xFFF8FAFC),
    ambientWarm: Color(0xFF7C3AED),
    ambientCool: Color(0xFF3B82F6),
  ),
  rose(
    label: 'Rose',
    primary: Color(0xFFFB7185),
    primaryBright: Color(0xFFFDA4AF),
    primaryDeep: Color(0xFF4A1824),
    button: Color(0xFFE11D48),
    buttonEnd: Color(0xFFF43F5E),
    onButton: Color(0xFFF8FAFC),
    ambientWarm: Color(0xFFE11D48),
    ambientCool: Color(0xFF8B5CF6),
  ),
  amber(
    label: 'Amber',
    primary: Color(0xFFF5B454),
    primaryBright: Color(0xFFFFCE84),
    primaryDeep: Color(0xFF4A3210),
    button: Color(0xFFD97706),
    buttonEnd: Color(0xFFF59E0B),
    onButton: Color(0xFF0B0D12),
    ambientWarm: Color(0xFFD97706),
    ambientCool: Color(0xFF3B82F6),
  );

  const AppPalette({
    required this.label,
    required this.primary,
    required this.primaryBright,
    required this.primaryDeep,
    required this.button,
    required this.buttonEnd,
    required this.onButton,
    required this.ambientWarm,
    required this.ambientCool,
  });

  final String label;
  final Color primary;
  final Color primaryBright;
  final Color primaryDeep;
  final Color button;
  final Color buttonEnd;
  final Color onButton;
  final Color ambientWarm;
  final Color ambientCool;

  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [buttonEnd, button],
  );

  LinearGradient get signalGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBright, button],
  );

  LinearGradient get railSheen => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      ambientWarm.withValues(alpha: 0.14),
      ambientCool.withValues(alpha: 0.0),
    ],
  );
}

/// Exposes the active [AppPalette] to widgets via [ThemeData.extensions].
@immutable
class AppPaletteTheme extends ThemeExtension<AppPaletteTheme> {
  const AppPaletteTheme(this.palette);

  final AppPalette palette;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPaletteTheme>()?.palette ??
      AppPalette.coral;

  @override
  AppPaletteTheme copyWith({AppPalette? palette}) =>
      AppPaletteTheme(palette ?? this.palette);

  @override
  AppPaletteTheme lerp(ThemeExtension<AppPaletteTheme>? other, double t) {
    if (other is! AppPaletteTheme) return this;
    return t < 0.5 ? this : other;
  }
}
