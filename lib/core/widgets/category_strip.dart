import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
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
    final strip = ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: EdgeInsets.only(left: layout.gutter, right: layout.gutter / 2),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(width: Space.lg),
      itemBuilder: (context, index) {
        final item = items[index];
        final selected = item.id == selectedId;
        return FocusableCard(
          onSelect: () => onSelect(item.id),
          borderRadius: Radii.pill,
          scale: 1.04,
          showIdleBorder: false,
          semanticLabel: '${item.label}, ${item.count} channels',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Motion.emphasized,
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: selected ? AppColors.paperGradient : AppColors.chipIdle,
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(
                color: selected ? Colors.transparent : AppColors.borderStrong,
              ),
              boxShadow: selected ? Elevation.signalGlow : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0,
                    color: selected
                        ? AppColors.onPaper
                        : AppColors.textSecondary,
                  ),
                  child: Text(item.label),
                ),
                const SizedBox(width: 7),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: selected
                        ? AppColors.onPaper.withValues(alpha: 0.66)
                        : AppColors.textFaint,
                  ),
                  child: Text('${item.count}'),
                ),
              ],
            ),
          ),
        );
      },
    );

    return SizedBox(
      height: 52,
      child: Center(
        child: fadeTrailing
            ? ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0, 0.94, 1],
                ).createShader(bounds),
                child: strip,
              )
            : strip,
      ),
    );
  }
}
