import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Airlit app icon badge and Sora wordmark, adaptive to light and dark themes.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.showWordmark = true,
    this.size = 28,
    this.tagline = false,
  });

  final bool showWordmark;
  final double size;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.24),
            border: Border.all(
              color: (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black)
                  .withValues(alpha: 0.10),
              width: 0.75,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/branding/airlit_logo.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Airlit',
                style: AppTypography.brandMark(colors.textPrimary)
                    .copyWith(fontSize: size * 0.62),
              ),
              if (tagline)
                Text(
                  'Live television',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: colors.textMuted),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
