import 'package:material_ui/material_ui.dart';

/// The colour language of Aurenda: a graphite broadcast console at night.
///
/// Chrome stays neutral. A single amber tally light marks the active action
/// or selection, and red is reserved for live signals and failures.
abstract final class AppColors {
  static const Color background = Color(0xFF0A0B0D);
  static const Color surface = Color(0xFF101113);
  static const Color surfaceElevated = Color(0xFF16181B);
  static const Color surfaceHigh = Color(0xFF1D2024);
  static const Color surfaceHighest = Color(0xFF262A2F);

  /// The tally light: selection, focus and the one action that matters.
  static const Color primary = Color(0xFFE7A94A);
  static const Color primaryBright = Color(0xFFF3C77C);
  static const Color primaryDeep = Color(0xFF7A5420);

  /// Warm paper for primary buttons and the brand mark.
  static const Color paper = Color(0xFFECEAE4);
  static const Color onPaper = Color(0xFF111214);

  static const Color accent = primary;
  static const Color live = Color(0xFFF0565F);
  static const Color warning = Color(0xFFD9A441);
  static const Color danger = Color(0xFFF07070);
  static const Color success = Color(0xFF63C08D);

  static const Color ink = Color(0xFF0A0B0D);

  static const Color textPrimary = Color(0xFFF1EFE9);
  static const Color textSecondary = Color(0xFFA7ADB5);
  static const Color textMuted = Color(0xFF767D87);
  static const Color textFaint = Color(0xFF4C535C);

  static const Color border = Color(0x14FFFFFF);
  static const Color borderStrong = Color(0x29FFFFFF);
  static const Color scrim = Color(0xE60A0B0D);

  /// Functional image scrim, not decoration.
  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x000A0B0D), Color(0xD90A0B0D)],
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
