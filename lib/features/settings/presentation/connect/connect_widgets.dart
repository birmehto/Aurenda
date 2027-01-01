import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/focusable_card.dart';

/// Labelled text input for the Xtream and M3U provider forms.
class ConnectField extends StatelessWidget {
  const ConnectField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.onSubmitted,
    this.trailing,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: colors.textSecondary),
          ),
        ),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
              FocusManager.instance.primaryFocus?.nextFocus();
              return KeyEventResult.handled;
            }
            if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
              FocusManager.instance.primaryFocus?.previousFocus();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            autocorrect: false,
            enableSuggestions: false,
            style: TextStyle(fontSize: 14.5, color: colors.textPrimary),
            decoration: InputDecoration(hintText: hint, suffixIcon: trailing),
          ),
        ),
      ],
    );
  }
}

/// Segment inside the flat provider source selector (`Public | Xtream | M3U`).
class SourceMethodTab extends StatelessWidget {
  const SourceMethodTab({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelect,
    this.autofocus = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onSelect;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = context.accentColor;
    return FocusableCard(
      onSelect: onSelect,
      autofocus: autofocus,
      borderRadius: Radii.sm,
      semanticLabel: '$label provider',
      semanticToggled: selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: selected ? colors.borderStrong : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? accent : colors.textMuted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? colors.textPrimary : colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Labelled select field opening the searchable picker dialog.
class ConnectSelector extends StatelessWidget {
  const ConnectSelector({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
        FocusableCard(
          onSelect: onTap,
          borderRadius: Radii.md,
          semanticLabel: '$label: $value',
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colors.textMuted),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14.5),
                  ),
                ),
                Icon(
                  Icons.unfold_more_rounded,
                  size: 18,
                  color: colors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Quiet wide-layout overview column shown beside the Connect form.
class ConnectPitch extends StatelessWidget {
  const ConnectPitch({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    const points = [
      (
        Icons.public_rounded,
        'Public directory',
        'Community-maintained iptv-org lists with no account required.',
      ),
      (
        Icons.dns_outlined,
        'Your own provider',
        'Connect any Xtream Codes login or direct M3U playlist URL.',
      ),
      (
        Icons.lock_outline_rounded,
        'Private storage',
        'Credentials remain in this device’s keystore.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandMark(size: 30),
        const SizedBox(height: Space.xxxl),
        Text(
          'Live television without the clutter.',
          style: theme.textTheme.displayLarge,
        ),
        const SizedBox(height: Space.md),
        Text(
          'Browse open public channels immediately, or sign in with your own provider.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: Space.xxl),
        for (var i = 0; i < points.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(points[i].$1, size: 18, color: colors.textMuted),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(points[i].$2, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(points[i].$3, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (i < points.length - 1) const SizedBox(height: Space.lg),
        ],
      ],
    );
  }
}

/// Inline validation or connection error notice.
class ConnectErrorBanner extends StatelessWidget {
  const ConnectErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: colors.danger.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: colors.danger.withValues(alpha: 0.36)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: colors.danger),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
