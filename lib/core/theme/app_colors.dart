import 'package:material_ui/material_ui.dart';

/// The colour language of Aurenda: a deep midnight-obsidian canvas, cool slate
/// tonal surfaces, and a single crisp electric-azure accent.
///
/// Zero muddy browns or clashing cream buttons: functional surfaces stay calm
/// and monochrome while azure marks active selection, focus, and primary
/// actions with high WCAG contrast.
abstract final class AppColors {
  // Canvas — deep midnight obsidian, neutral and cool so artwork pops.
  static const Color background = Color(0xFF060A11);
  static const Color surface = Color(0xFF0C121C);
  static const Color surfaceElevated = Color(0xFF111A27);
  static const Color surfaceHigh = Color(0xFF1B2738);
  static const Color surfaceHighest = Color(0xFF27364C);

  /// The signal: selection, active focus, switches, and progress indicators.
  static const Color primary = Color(0xFF4F8EFF);
  static const Color primaryBright = Color(0xFF82B4FF);
  static const Color primaryDeep = Color(0xFF16305E);

  /// Primary action button fill & label (WCAG AA > 5.1:1).
  static const Color paper = Color(0xFF2563EB);
  static const Color onPaper = Color(0xFFF8FAFC);

  /// Neutral studio-white plate for channel logos so dark artwork stays crisp
  /// without picking up the accent button color.
  static const Color logoPlate = Color(0xFFF3F5F8);
  static const Color logoPlateDark = Color(0xFF1A2230);

  static const Color accent = primary;
  static const Color live = Color(0xFFFF4D6A);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color success = Color(0xFF34D399);

  static const Color ink = Color(0xFF070B12);

  static const Color textPrimary = Color(0xFFF3F6FB);
  static const Color textSecondary = Color(0xFFB9C5D6);
  static const Color textMuted = Color(0xFF8D9BB0);
  static const Color textFaint = Color(0xFF6F7E93);

  static const Color border = Color(0x1CFFFFFF);
  static const Color borderStrong = Color(0x36FFFFFF);
  static const Color scrim = Color(0xE6070B12);

  /// Cool ambient light used only by the backdrop: sapphire high-left and
  /// subtle cyan-teal low-right.
  static const Color ambientCool = Color(0xFF06B6D4);
  static const Color ambientWarm = Color(0xFF2563EB);

  /// Unified azure primary button gradient.
  static const LinearGradient paperGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
  );

  static const LinearGradient signalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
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
    colors: [Color(0xFF182333), Color(0xFF0E1520)],
  );

  /// Primary panel fill: slightly more luminous than the canvas so cards read
  /// as distinct surfaces without needing heavy borders.
  static const LinearGradient panelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF162131), Color(0xFF0C131E)],
  );

  /// Raised panel fill for hero and provider cards.
  static const LinearGradient panelGradientRaised = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A2739), Color(0xFF0C121C)],
  );

  static const LinearGradient focusWash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x264F8EFF), Color(0x004F8EFF), Color(0x124F8EFF)],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient chipIdle = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1D293D), Color(0xFF131C2B)],
  );

  static const LinearGradient railSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x1F2563EB), Color(0x0006B6D4)],
  );

  /// Functional scrim over artwork so captions stay legible.
  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00070B12), Color(0x00070B12), Color(0xE6070B12)],
    stops: [0, 0.45, 1],
  );

  /// Hero scrim: deep obsidian bottom for text readability.
  static const LinearGradient heroScrim = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xCC0A0F18), Color(0x73070B12), Color(0xF2070B12)],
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
