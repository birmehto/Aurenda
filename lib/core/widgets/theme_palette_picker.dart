import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'focusable_card.dart';

/// Compact color-swatch picker for switching Aurenda's accent theme live.
class ThemePalettePicker extends StatelessWidget {
  const ThemePalettePicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.compact = false,
  });

  final AppPalette selected;
  final ValueChanged<AppPalette> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 24.0 : 32.0;
    return Wrap(
      spacing: compact ? Space.sm : Space.md,
      runSpacing: Space.sm,
      children: [
        for (final palette in AppPalette.values)
          Tooltip(
            message: palette.label,
            child: FocusableCard(
              onSelect: () => onSelected(palette),
              borderRadius: Radii.pill,
              scale: 1.06,
              showIdleBorder: false,
              semanticLabel: palette == selected
                  ? '${palette.label} theme, selected'
                  : '${palette.label} theme',
              child: AnimatedContainer(
                duration: Motion.fast,
                curve: Motion.emphasized,
                padding: EdgeInsets.all(compact ? 3 : 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette == selected
                        ? palette.primaryBright
                        : AppColors.border,
                    width: palette == selected ? 1.8 : 1,
                  ),
                ),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    gradient: palette.buttonGradient,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: palette == selected
                      ? Icon(
                          Icons.check_rounded,
                          size: compact ? 13 : 16,
                          color: palette.onButton,
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
