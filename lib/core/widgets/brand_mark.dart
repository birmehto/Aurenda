import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';

/// Flat broadcast mark: the Airlit stacked-signal mark tinted to the active
/// palette on a deep obsidian tile, with the wordmark set in Sora.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.showWordmark = true,
    this.size = 32,
    this.tagline = false,
  });

  final bool showWordmark;
  final double size;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          padding: EdgeInsets.all(size * 0.16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(size * 0.24),
            border: Border.all(
              color: palette.primary.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Image.asset(
            'assets/branding/airlit_mark.png',
            color: palette.primary,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Airlit',
                style: AppTypography.brandMark.copyWith(fontSize: size * 0.5),
              ),
              if (tagline)
                Text(
                  'Live television',
                  style: AppTypography.textTheme.labelSmall?.copyWith(
                    fontSize: size * 0.26,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
