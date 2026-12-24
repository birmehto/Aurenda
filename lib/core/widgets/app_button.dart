import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'focusable_card.dart';

/// Primary and secondary actions with consistent focus treatment.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = true,
    this.destructive = false,
    this.autofocus = false,
    this.expanded = false,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final bool destructive;
  final bool autofocus;
  final bool expanded;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    final enabled = onPressed != null;
    final foreground = !enabled
        ? AppColors.textMuted
        : destructive
        ? AppColors.danger
        : primary
        ? palette.onButton
        : AppColors.textPrimary;

    final labelText = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: foreground,
      ),
    );
    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 8),
        ],
        if (expanded) Flexible(child: labelText) else labelText,
      ],
    );

    final button = FocusableCard(
      onSelect: onPressed,
      autofocus: autofocus,
      focusNode: focusNode,
      borderRadius: Radii.md,
      scale: 1.03,
      semanticLabel: label,
      enabled: enabled,
      focusBorderColor: destructive
          ? AppColors.danger
          : primary && enabled
          ? palette.primaryBright
          : null,
      child: AnimatedContainer(
        duration: Motion.base,
        curve: Motion.emphasized,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        decoration: BoxDecoration(
          gradient: !enabled || destructive
              ? null
              : primary
              ? palette.buttonGradient
              : AppColors.surfaceLift,
          color: !enabled
              ? AppColors.surfaceHigh
              : destructive
              ? AppColors.danger.withValues(alpha: 0.10)
              : null,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(
            color: destructive
                ? AppColors.danger.withValues(alpha: 0.40)
                : primary && enabled
                ? Colors.white.withValues(alpha: 0.14)
                : AppColors.borderStrong,
          ),
          boxShadow: primary && enabled && !destructive
              ? [
                  BoxShadow(
                    color: palette.button.withValues(alpha: 0.32),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: content,
      ),
    );

    if (expanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
