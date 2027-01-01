import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';
import 'focusable_card.dart';

/// Flat, high-contrast button shared across screens and dialogs.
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
    final colors = context.colors;
    final enabled = onPressed != null;

    final Color bg;
    final Color fg;
    final Color? border;

    if (!enabled) {
      bg = colors.surfaceHigh;
      fg = colors.textMuted;
      border = null;
    } else if (destructive && primary) {
      bg = colors.danger;
      fg = Colors.white;
      border = null;
    } else if (destructive) {
      bg = Colors.transparent;
      fg = colors.danger;
      border = colors.danger.withValues(alpha: 0.48);
    } else if (primary) {
      bg = context.accentButtonColor;
      fg = context.onAccentButton;
      border = null;
    } else {
      bg = colors.surface;
      fg = colors.textPrimary;
      border = colors.borderStrong;
    }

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
        color: fg,
      ),
    );

    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: Space.sm),
        ],
        Flexible(child: labelText),
      ],
    );

    final button = FocusableCard(
      onSelect: onPressed,
      autofocus: autofocus,
      focusNode: focusNode,
      borderRadius: Radii.md,
      semanticLabel: label,
      enabled: enabled,
      focusBorderColor: destructive ? colors.danger : context.accentColor,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(Radii.md),
          border: border != null ? Border.all(color: border) : null,
        ),
        child: expanded
            ? Center(child: content)
            : Center(widthFactor: 1, child: content),
      ),
    );

    if (expanded) return SizedBox(width: double.infinity, child: button);
    return button;
  }
}
