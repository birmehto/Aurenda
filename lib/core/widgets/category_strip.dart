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
          borderRadius: Radii.sm,
          scale: 1.03,
          showIdleBorder: false,
          semanticLabel: '${item.label}, ${item.count} channels',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                  child: Text(item.label),
                ),
                const SizedBox(width: 6),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: selected
                        ? AppColors.primaryBright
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

    return Container(
      height: 40,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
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
    );
  }
}
