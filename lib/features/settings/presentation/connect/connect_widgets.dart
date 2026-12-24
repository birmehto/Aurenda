import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/focusable_card.dart';

/// A labelled text field used by the Xtream and M3U forms.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
        ),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          // Text fields swallow directional focus traversal on their own, so
          // up/down must move between form rows explicitly for D-pad and
          // keyboard users.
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
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(hintText: hint, suffixIcon: trailing),
          ),
        ),
      ],
    );
  }
}

/// One of the three source methods (public directory, Xtream, M3U).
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
    final palette = AppPaletteTheme.of(context);
    return FocusableCard(
      onSelect: onSelect,
      autofocus: autofocus,
      borderRadius: Radii.sm,
      scale: 1.02,
      semanticLabel: '$label provider',
      child: AnimatedContainer(
        duration: Motion.base,
        curve: Motion.emphasized,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? palette.primaryDeep : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: selected
                ? palette.primary.withValues(alpha: 0.7)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? palette.primaryBright : AppColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A labelled select field. Tapping it opens the picker sheet, which keeps the
/// long country list out of the form body.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        FocusableCard(
          onSelect: onTap,
          borderRadius: Radii.md,
          scale: 1.01,
          semanticLabel: '$label: $value',
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: AppColors.textMuted),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The wide-layout pitch panel shown beside the form.
class ConnectPitch extends StatelessWidget {
  const ConnectPitch({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const points = [
      (
        Icons.public_rounded,
        'Public directory',
        'iptv-org channels, no account required.',
      ),
      (
        Icons.dns_outlined,
        'Your own provider',
        'Xtream Codes or a direct M3U playlist.',
      ),
      (
        Icons.lock_outline_rounded,
        'Local credentials',
        'Stored in this device’s keystore.',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandMark(),
        const SizedBox(height: Space.xxl),
        Text(
          'Live TV,\nwithout the set-top box.',
          style: theme.textTheme.displayMedium,
        ),
        const SizedBox(height: Space.md),
        Text(
          'Aurenda browses your provider and plays the channel you choose. Nothing else.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Space.xl),
        Container(
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(
            gradient: AppColors.surfaceLift,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: AppColors.border),
            boxShadow: Elevation.card,
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: AppPaletteTheme.of(context).signalGradient,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Icon(
                  Icons.live_tv_rounded,
                  color: AppPaletteTheme.of(context).onButton,
                  size: 22,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Live television', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Public channels on the air now',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.live.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(
                    color: AppColors.live.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.live,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textPrimary,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xxl),
        for (var i = 0; i < points.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Icon(
                  points[i].$1,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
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
          ).appStagger(i + 2),
          const SizedBox(height: Space.lg),
        ],
      ],
    );
  }
}

/// Inline validation/connection failure, announced to assistive tech.
class ConnectErrorBanner extends StatelessWidget {
  const ConnectErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Radii.sm),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 17,
            color: AppColors.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
