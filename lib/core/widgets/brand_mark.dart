import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';

/// Flat broadcast mark: a play glyph on the active palette tile, with the
/// wordmark set in Sora.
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
          decoration: BoxDecoration(
            gradient: palette.buttonGradient,
            borderRadius: BorderRadius.circular(size * 0.24),
          ),
          child: Icon(
            Icons.play_arrow_rounded,
            color: palette.onButton,
            size: size * 0.64,
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Aurenda',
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
