import 'package:material_ui/material_ui.dart';

/// The colour language of Aurenda: a cinema-black canvas, tonal surfaces that
/// separate by light rather than by lines, and a single warm signal colour.
///
/// The amber is deliberately scarce: it marks what is live, what is selected,
/// and the one action that matters. Everything else is monochrome.
abstract final class AppColors {
  // Canvas — near-black, so artwork carries the colour.
  static const Color background = Color(0xFF07080A);
  static const Color surface = Color(0xFF0E1013);
  static const Color surfaceElevated = Color(0xFF15171C);
  static const Color surfaceHigh = Color(0xFF1C1F25);
  static const Color surfaceHighest = Color(0xFF24282F);

  /// The signal: live dots, selection, primary action.
  static const Color primary = Color(0xFFF5B454);
  static const Color primaryBright = Color(0xFFFFCE84);
  static const Color primaryDeep = Color(0xFF6E4A16);

  /// Warm paper for primary buttons and the brand mark.
  static const Color paper = Color(0xFFF4F1EA);
  static const Color onPaper = Color(0xFF101114);

  static const Color accent = primary;
  static const Color live = Color(0xFFFF5A62);
  static const Color warning = Color(0xFFE0A94B);
  static const Color danger = Color(0xFFFF7B7B);
  static const Color success = Color(0xFF6ACB95);

  static const Color ink = Color(0xFF07080A);

  static const Color textPrimary = Color(0xFFF6F4EF);
  static const Color textSecondary = Color(0xFFAEB5BF);
  static const Color textMuted = Color(0xFF8E969F);
  static const Color textFaint = Color(0xFF7C848E);

  static const Color border = Color(0x12FFFFFF);
  static const Color borderStrong = Color(0x24FFFFFF);
  static const Color scrim = Color(0xE607080A);

  /// Cool ambient light used only by the backdrop: enough to give the black
  /// canvas depth, never enough to read as a second brand colour.
  static const Color ambientCool = Color(0xFF3E5BD6);
  static const Color ambientWarm = Color(0xFFF5B454);

  /// The signal palette. Warm paper is the primary action; amber is reserved
  /// for focus, live signals and the selected navigation state.
  static const LinearGradient paperGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFDF8), Color(0xFFEDE7DA)],
  );

  static const LinearGradient signalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFD79A), Color(0xFFF5B454)],
  );

  /// A barely-there top highlight that gives flat cards a glass edge.
  static const LinearGradient surfaceGloss = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x0DFFFFFF), Color(0x00FFFFFF)],
    stops: [0, 0.55],
  );

  static const LinearGradient surfaceLift = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF191C22), Color(0xFF111318)],
  );

  static const LinearGradient focusWash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x2EF5B454), Color(0x00F5B454), Color(0x14F5B454)],
    stops: [0, 0.55, 1],
  );

  static const LinearGradient chipIdle = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22262D), Color(0xFF15181D)],
  );

  static const LinearGradient railSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x1AF5B454), Color(0x00F5B454)],
  );

  /// Functional scrim over artwork so captions stay legible.
  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x0007080A), Color(0x0007080A), Color(0xE607080A)],
    stops: [0, 0.45, 1],
  );

  /// Hero scrim: dark bottom for text, a whisper of amber from the light side.
  static const LinearGradient heroScrim = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xCC0A0B0D), Color(0x7307080A), Color(0xF207080A)],
    stops: [0, 0.55, 1],
  );

  /// Palette used to give logo-less channels a stable identity. Each entry is
  /// a deep base and a legible tint rather than a decorative gradient.
  static const List<List<Color>> channelPalettes = [
    [Color(0xFF1B2350), Color(0xFF9AAEEA)],
    [Color(0xFF0F2E3D), Color(0xFF6FD3C8)],
    [Color(0xFF3A1C33), Color(0xFFE68BBF)],
    [Color(0xFF2A2412), Color(0xFFE0BE79)],
    [Color(0xFF14253A), Color(0xFF8DB5E8)],
    [Color(0xFF2E1B12), Color(0xFFE6A57A)],
    [Color(0xFF1B2A1C), Color(0xFF9BD39F)],
    [Color(0xFF26163B), Color(0xFFC79BE6)],
  ];
}
