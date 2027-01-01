import 'package:material_ui/material_ui.dart';

/// Static dark cinema palette tokens (used for system chrome, the always-black
/// video player, and contrast tests). Adaptive screens should read semantic
/// colors through [AirlitColors.of] so light and dark modes stay consistent.
abstract final class AppColors {
  static const Color background = Color(0xFF09090C);
  static const Color surface = Color(0xFF131318);
  static const Color surfaceElevated = Color(0xFF1B1B23);
  static const Color surfaceHigh = Color(0xFF252530);
  static const Color border = Color(0xFF262632);
  static const Color borderStrong = Color(0xFF3A3A4A);

  static const Color textPrimary = Color(0xFFF5F5F8);
  static const Color textSecondary = Color(0xFFBCBCC8);
  static const Color textMuted = Color(0xFF8F8FA0);

  static const Color live = Color(0xFFE5484D);
  static const Color success = Color(0xFF30A46C);
  static const Color warning = Color(0xFFE5A00D);
  static const Color danger = Color(0xFFE5484D);

  /// Stable, refined channel identity palettes (rich dark stage base + crisp
  /// tint accent) used for spotlight ambient bleed, artwork stages, and
  /// logo-less monograms.
  static const List<List<Color>> channelPalettes = [
    [Color(0xFF16243D), Color(0xFF6FA0EC)],
    [Color(0xFF122C30), Color(0xFF5DC2B8)],
    [Color(0xFF291B3D), Color(0xFFA98DE8)],
    [Color(0xFF142938), Color(0xFF69B9E0)],
    [Color(0xFF271F3A), Color(0xFF9AA8E5)],
    [Color(0xFF361928), Color(0xFFE08CB8)],
    [Color(0xFF142C24), Color(0xFF66C99E)],
    [Color(0xFF332417), Color(0xFFE2AE70)],
  ];
}

/// Semantic surface, hairline, text, and status colors provided via [ThemeData]
/// for both Dark (default) and Light broadcast themes.
@immutable
class AirlitColors extends ThemeExtension<AirlitColors> {
  const AirlitColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceHigh,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.live,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceHigh;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color live;
  final Color success;
  final Color warning;
  final Color danger;

  static const AirlitColors dark = AirlitColors(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceElevated: AppColors.surfaceElevated,
    surfaceHigh: AppColors.surfaceHigh,
    border: AppColors.border,
    borderStrong: AppColors.borderStrong,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    live: AppColors.live,
    success: AppColors.success,
    warning: AppColors.warning,
    danger: AppColors.danger,
  );

  static const AirlitColors light = AirlitColors(
    background: Color(0xFFF3F3F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFECECF2),
    surfaceHigh: Color(0xFFE2E2EC),
    border: Color(0xFFDADAE5),
    borderStrong: Color(0xFFB8B8CA),
    textPrimary: Color(0xFF121217),
    textSecondary: Color(0xFF454552),
    textMuted: Color(0xFF626272),
    live: Color(0xFFC93038),
    success: Color(0xFF1F7A4D),
    warning: Color(0xFF9A6700),
    danger: Color(0xFFC93038),
  );

  static AirlitColors of(BuildContext context) =>
      Theme.of(context).extension<AirlitColors>() ?? dark;

  @override
  AirlitColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceHigh,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? live,
    Color? success,
    Color? warning,
    Color? danger,
  }) => AirlitColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    surfaceHigh: surfaceHigh ?? this.surfaceHigh,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    live: live ?? this.live,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
  );

  @override
  AirlitColors lerp(ThemeExtension<AirlitColors>? other, double t) {
    if (other is! AirlitColors) return this;
    return AirlitColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      live: Color.lerp(live, other.live, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension AirlitColorsContextX on BuildContext {
  AirlitColors get colors => AirlitColors.of(this);
}
