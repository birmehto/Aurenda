import 'package:material_ui/material_ui.dart';

/// Selectable accent themes for Airlit. Every fill color is calibrated for
/// ≥ 5.0:1 contrast with white label text and crisp visibility against both
/// dark obsidian and light paper surfaces.
enum AppPalette {
  coral(
    label: 'Airlit',
    darkAccent: Color(0xFFF27457),
    darkButton: Color(0xFFC93E22),
    darkContainer: Color(0xFF331812),
    lightAccent: Color(0xFFB93218),
    lightButton: Color(0xFFC4371B),
    lightContainer: Color(0xFFFBEAE6),
  ),
  azure(
    label: 'Azure',
    darkAccent: Color(0xFF6BA3FF),
    darkButton: Color(0xFF2563EB),
    darkContainer: Color(0xFF142442),
    lightAccent: Color(0xFF1D4ED8),
    lightButton: Color(0xFF1D4ED8),
    lightContainer: Color(0xFFE8F0FE),
  ),
  emerald(
    label: 'Emerald',
    darkAccent: Color(0xFF34D399),
    darkButton: Color(0xFF047857),
    darkContainer: Color(0xFF0E2C22),
    lightAccent: Color(0xFF047857),
    lightButton: Color(0xFF047857),
    lightContainer: Color(0xFFE6F6F0),
  ),
  violet(
    label: 'Violet',
    darkAccent: Color(0xFFA78BFA),
    darkButton: Color(0xFF6D28D9),
    darkContainer: Color(0xFF23193F),
    lightAccent: Color(0xFF6D28D9),
    lightButton: Color(0xFF6D28D9),
    lightContainer: Color(0xFFF0ECFE),
  ),
  rose(
    label: 'Rose',
    darkAccent: Color(0xFFFB7185),
    darkButton: Color(0xFFBE123C),
    darkContainer: Color(0xFF381620),
    lightAccent: Color(0xFFBE123C),
    lightButton: Color(0xFFBE123C),
    lightContainer: Color(0xFFFCE8EC),
  ),
  amber(
    label: 'Amber',
    darkAccent: Color(0xFFF5B454),
    darkButton: Color(0xFFB45309),
    darkContainer: Color(0xFF33230D),
    lightAccent: Color(0xFF92400E),
    lightButton: Color(0xFF92400E),
    lightContainer: Color(0xFFFEF3E2),
  );

  const AppPalette({
    required this.label,
    required this.darkAccent,
    required this.darkButton,
    required this.darkContainer,
    required this.lightAccent,
    required this.lightButton,
    required this.lightContainer,
  });

  final String label;
  final Color darkAccent;
  final Color darkButton;
  final Color darkContainer;
  final Color lightAccent;
  final Color lightButton;
  final Color lightContainer;

  /// Foreground color used for text, icons, focus rings, and links against
  /// the current surface brightness.
  Color accentFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkAccent : lightAccent;

  /// Solid high-contrast fill for primary buttons and active controls.
  Color buttonFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkButton : lightButton;

  /// Subtle tinted surface for selected states.
  Color containerFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkContainer : lightContainer;

  /// White passes ≥ 5.0:1 against every button color in both themes.
  Color get onButton => const Color(0xFFFFFFFF);
}

/// Exposes the active [AppPalette] through [ThemeData.extensions].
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

/// Convenience resolver so widgets read brightness-aware accent tokens cleanly
/// with one call.
extension AppPaletteContextX on BuildContext {
  AppPalette get palette => AppPaletteTheme.of(this);
  Brightness get brightness => Theme.of(this).brightness;
  Color get accentColor => palette.accentFor(brightness);
  Color get accentButtonColor => palette.buttonFor(brightness);
  Color get accentContainerColor => palette.containerFor(brightness);
  Color get onAccentButton => palette.onButton;
}
