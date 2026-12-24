import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'focusable_card.dart';

/// Accent theme picker: circular gradient swatches with an optional label row
/// so the active palette is readable without relying on the swatch alone.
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
    final size = compact ? 24.0 : 30.0;
    return Wrap(
      spacing: showLabels ? Space.sm : (compact ? 0 : Space.sm),
      runSpacing: showLabels ? Space.xs : (compact ? 0 : Space.sm),
      children: [
        for (final palette in AppPalette.values)
          Tooltip(
            message: palette.label,
            child: FocusableCard(
              onSelect: () => onSelected(palette),
              borderRadius: showLabels ? Radii.md : Radii.pill,
              scale: 1.04,
              showIdleBorder: false,
              semanticLabel: palette == selected
                  ? '${palette.label} theme, selected'
                  : '${palette.label} theme',
              semanticToggled: palette == selected,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Keep a comfortable 44px touch target even when the swatch
                  // itself is compact.
                  SizedBox(
                    width: showLabels ? 56 : 44,
                    height: 44,
                    child: Center(
                      child: AnimatedContainer(
                        duration: Motion.base,
                        curve: Motion.emphasized,
                        padding: EdgeInsets.all(compact ? 3 : 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface.withValues(alpha: 0.72),
                          border: Border.all(
                            color: palette == selected
                                ? palette.primaryBright
                                : AppColors.border,
                            width: palette == selected ? 1.8 : 1,
                          ),
                          boxShadow: palette == selected
                              ? [
                                  BoxShadow(
                                    color: palette.primary.withValues(
                                      alpha: 0.32,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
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
                  if (showLabels) ...[
                    const SizedBox(height: 5),
                    Text(
                      palette.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: palette == selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        letterSpacing: 0.1,
                        height: 1.2,
                        color: palette == selected
                            ? palette.primaryBright
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
