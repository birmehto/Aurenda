import 'package:material_ui/material_ui.dart';

/// The colour language of Airlit: a deep midnight-obsidian canvas, cool slate
/// tonal surfaces, and a single crisp electric-azure accent.
///
/// Zero muddy browns or clashing cream buttons: functional surfaces stay calm
/// and monochrome while azure marks active selection, focus, and primary
/// actions with high WCAG contrast.
abstract final class AppColors {
  // Canvas — deep obsidian matching the Airlit mark so coral & artwork pop.
  static const Color background = Color(0xFF0A090E);
  static const Color surface = Color(0xFF100F16);
  static const Color surfaceElevated = Color(0xFF15141D);
  static const Color surfaceHigh = Color(0xFF1E1D28);
  static const Color surfaceHighest = Color(0xFF292836);

  /// The signal: selection, active focus, switches, and progress indicators.
  static const Color primary = Color(0xFFFE5F41);
  static const Color primaryBright = Color(0xFFFF8B73);
  static const Color primaryDeep = Color(0xFF3D1A13);

  /// Primary action button fill & label.
  static const Color paper = Color(0xFFE84B2E);
  static const Color onPaper = Color(0xFFFFFFFF);

  /// Neutral studio-white plate for channel logos so dark artwork stays crisp
  /// without picking up the accent button color.
  static const Color logoPlate = Color(0xFFF3F5F8);
  static const Color logoPlateDark = Color(0xFF1A2230);

  static const Color accent = primary;
  static const Color live = Color(0xFFFF4D6A);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color success = Color(0xFF34D399);

  static const Color ink = Color(0xFF0A090E);

  static const Color textPrimary = Color(0xFFF3F6FB);
  static const Color textSecondary = Color(0xFFB9C5D6);
  static const Color textMuted = Color(0xFF8D9BB0);
  static const Color textFaint = Color(0xFF6F7E93);

  static const Color border = Color(0x1CFFFFFF);
  static const Color borderStrong = Color(0x36FFFFFF);
  static const Color scrim = Color(0xE60A090E);

  /// Subtle ambient light used only by the backdrop.
  static const Color ambientCool = Color(0xFF3B2230);
  static const Color ambientWarm = Color(0xFFFE5F41);

  /// Unified coral primary button gradient.
  static const LinearGradient paperGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFE5F41), Color(0xFFE84B2E)],
  );

  static const LinearGradient signalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8B73), Color(0xFFE84B2E)],
  );

  /// A barely-there top highlight that gives flat cards a crisp edge.
  static const LinearGradient surfaceGloss = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x0DFFFFFF), Color(0x00FFFFFF)],
    stops: [0, 0.55],
  );

  static const LinearGradient surfaceLift = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A1924), Color(0xFF100F16)],
  );

  /// Primary panel fill: slightly more luminous than the canvas so cards read
  /// as distinct surfaces without needing heavy borders.
  static const LinearGradient panelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF181722), Color(0xFF100F16)],
  );

  /// Raised panel fill for hero and provider cards.
  static const LinearGradient panelGradientRaised = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F1E2B), Color(0xFF100F16)],
  );

  static const LinearGradient focusWash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x26FE5F41), Color(0x00FE5F41), Color(0x12FE5F41)],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient chipIdle = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22212E), Color(0xFF15141D)],
  );

  static const LinearGradient railSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x1FFE5F41), Color(0x003B2230)],
  );

  /// Functional scrim over artwork so captions stay legible.
  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x000A090E), Color(0x000A090E), Color(0xE60A090E)],
    stops: [0, 0.45, 1],
  );

  /// Hero scrim: deep obsidian bottom for text readability.
  static const LinearGradient heroScrim = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xCC0D0C13), Color(0x730A090E), Color(0xF20A090E)],
    stops: [0, 0.55, 1],
  );

  /// Palette used to give logo-less channels a stable identity. Each entry is
  /// a deep base and a legible tint rather than a decorative gradient.
  static const List<List<Color>> channelPalettes = [
    [Color(0xFF162447), Color(0xFF7FB0FF)],
    [Color(0xFF0C2B3A), Color(0xFF5EEAD4)],
    [Color(0xFF2B1C3D), Color(0xFFC4B5FD)],
    [Color(0xFF142A3A), Color(0xFF7DD3FC)],
    [Color(0xFF1E2442), Color(0xFF93C5FD)],
    [Color(0xFF2E1A2B), Color(0xFFF0ABFC)],
    [Color(0xFF102A26), Color(0xFF6EE7B7)],
    [Color(0xFF271F3A), Color(0xFFA5B4FC)],
  ];
}
