import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'focusable_card.dart';

/// Flat accent theme picker with accessible 48dp touch targets and clear
/// selected state (outer ring + check mark).
class ThemePalettePicker extends StatelessWidget {
  const ThemePalettePicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.compact = false,
    this.showLabels = false,
  });

  final AppPalette selected;
  final ValueChanged<AppPalette> onSelected;
  final bool compact;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = context.brightness;
    final swatchSize = compact ? 22.0 : 28.0;

    final swatches = [
      for (final palette in AppPalette.values)
        Tooltip(
          message: palette.label,
          child: FocusableCard(
            onSelect: () => onSelected(palette),
            borderRadius: showLabels ? Radii.md : Radii.pill,
            semanticLabel: palette == selected
                ? '${palette.label} theme, selected'
                : '${palette.label} theme',
            semanticToggled: palette == selected,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: showLabels ? 6 : 0,
                vertical: 4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: showLabels ? 48 : (compact ? 36 : 44),
                    height: 40,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: palette == selected
                                ? palette.accentFor(brightness)
                                : Colors.transparent,
                            width: 1.8,
                          ),
                        ),
                        child: Container(
                          width: swatchSize,
                          height: swatchSize,
                          decoration: BoxDecoration(
                            color: palette.buttonFor(brightness),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: palette == selected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: compact ? 13 : 15,
                                  color: palette.onButton,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  if (showLabels) ...[
                    const SizedBox(height: 2),
                    Text(
                      palette.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: palette == selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: palette == selected
                            ? colors.textPrimary
                            : colors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
    ];

    if (compact) {
      return Row(mainAxisSize: MainAxisSize.min, children: swatches);
    }

    return Wrap(
      spacing: showLabels ? Space.sm : 2,
      runSpacing: showLabels ? Space.sm : 2,
      children: swatches,
    );
  }
}
