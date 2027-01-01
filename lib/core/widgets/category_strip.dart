import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import '../utils/app_layout.dart';
import 'focusable_card.dart';

/// One entry in a [CategoryStrip]. A null [id] represents "All".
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

/// Horizontal underline category bar inspired by editorial TV guides.
/// Avoids floating pill clutter while making the active filter unmistakable
/// via both accent color, font weight, and a 2px bottom indicator bar.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelect,
    this.showBottomDivider = true,
  });

  final List<CategoryStripItem> items;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final layout = AppLayout.of(context);
    final colors = context.colors;
    final accent = context.accentColor;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: showBottomDivider
            ? Border(bottom: BorderSide(color: colors.border))
            : null,
      ),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: layout.gutter),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: Space.xs),
          itemBuilder: (context, index) {
            final item = items[index];
            final selected = item.id == selectedId;
            return FocusableCard(
              onSelect: () => onSelect(item.id),
              borderRadius: Radii.sm,
              semanticLabel: '${item.label}, ${item.count} channels',
              semanticToggled: selected,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: Space.md),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected
                            ? colors.textPrimary
                            : colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${item.count}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: selected ? accent : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
