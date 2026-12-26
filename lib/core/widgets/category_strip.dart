import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import '../utils/app_layout.dart';
import 'focusable_card.dart';

/// One entry in a [CategoryStrip]. A null [id] is the "All channels" entry.
class CategoryStripItem {
  const CategoryStripItem({
    required this.id,
    required this.label,
    required this.count,
  });

  final String? id;
  final String label;
  final int count;
}

/// Horizontal category tabs with an underline tally on the selection. Used by
/// Home (navigate to a category) and Live TV (filter in place) so both read as
/// the same control, edge fade included.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelect,
    this.fadeTrailing = true,
  });

  final List<CategoryStripItem> items;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final bool fadeTrailing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final palette = AppPaletteTheme.of(context);
    final strip = ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: layout.gutter),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
      itemBuilder: (context, index) {
        final item = items[index];
        final selected = item.id == selectedId;
        return Align(
          alignment: Alignment.center,
          child: FocusableCard(
            onSelect: () => onSelect(item.id),
            borderRadius: Radii.pill,
            scale: 1.03,
            showIdleBorder: false,
            semanticLabel: '${item.label}, ${item.count} channels',
            child: AnimatedContainer(
              duration: Motion.fast,
              curve: Motion.emphasized,
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: selected ? palette.buttonGradient : null,
                color: selected ? null : AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.16)
                      : AppColors.border,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: palette.button.withValues(alpha: 0.24),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: Motion.fast,
                    curve: Motion.curve,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: 0,
                      color: selected
                          ? palette.onButton
                          : AppColors.textSecondary,
                    ),
                    child: Text(item.label),
                  ),
                  const SizedBox(width: 7),
                  AnimatedDefaultTextStyle(
                    duration: Motion.fast,
                    curve: Motion.curve,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: selected
                          ? palette.onButton.withValues(alpha: 0.76)
                          : AppColors.textFaint,
                    ),
                    child: Text('${item.count}'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    return SizedBox(
      height: 48,
      child: fadeTrailing
          ? ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.transparent,
                  Colors.white,
                  Colors.white,
                  Colors.transparent,
                ],
                stops: [0, 0.025, 0.94, 1],
              ).createShader(bounds),
              child: strip,
            )
          : strip,
    );
  }
}
