import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/focusable_card.dart';

/// A titled group of preference rows.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, right: 2, bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 3,
                  margin: const EdgeInsets.only(right: 9),
                  decoration: BoxDecoration(
                    gradient: AppPaletteTheme.of(context).signalGradient,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.panelGradient,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x52000000),
                  blurRadius: 26,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  children[index],
                  if (index != children.length - 1)
                    const Divider(
                      height: 1,
                      indent: Space.lg,
                      endIndent: Space.lg,
                      color: AppColors.border,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({
    required this.icon,
    required this.color,
    this.tinted = false,
  });

  final IconData icon;
  final Color color;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: tinted ? null : AppColors.chipIdle,
        color: tinted ? color.withValues(alpha: 0.12) : null,
        borderRadius: BorderRadius.circular(Radii.sm),
        border: Border.all(
          color: tinted
              ? color.withValues(alpha: 0.34)
              : AppColors.borderStrong.withValues(alpha: 0.55),
        ),
        boxShadow: tinted
            ? null
            : const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.autofocus = false,
    this.tint,
    this.semanticToggled,
    this.showChevron,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool autofocus;
  final Color? tint;
  final bool? semanticToggled;

  /// Whether to draw the trailing chevron. Defaults to showing it only on
  /// tappable rows without a custom trailing control, so information rows
  /// never look actionable.
  final bool? showChevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPaletteTheme.of(context);
    final iconColor = tint ?? palette.primaryBright;
    final chevron = showChevron ?? (onTap != null && trailing == null);

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
      child: Row(
        children: [
          if (icon != null) ...[
            _TileIcon(icon: icon!, color: iconColor, tinted: tint != null),
            const SizedBox(width: Space.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.42,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.md), trailing!],
          if (chevron) ...[
            SizedBox(width: trailing != null ? 4 : Space.sm),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textFaint,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return row;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: FocusableCard(
        onSelect: onTap,
        autofocus: autofocus,
        borderRadius: Radii.md,
        scale: 1.0,
        showIdleBorder: false,
        semanticToggled: semanticToggled,
        child: row,
      ),
    );
  }
}

/// A settings row whose control sits below the label, so choices stay
/// readable on narrow screens.
class SettingsStackedTile extends StatelessWidget {
  const SettingsStackedTile({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPaletteTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 14, Space.lg, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Align controls under the label on wide cards; let them use the
          // full width on phones so swatches and chips do not wrap early.
          final indent = icon != null && constraints.maxWidth >= 440
              ? 46.0
              : 0.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    _TileIcon(icon: icon!, color: palette.primaryBright),
                    const SizedBox(width: Space.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            height: 1.3,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              height: 1.42,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              Padding(
                padding: EdgeInsets.only(left: indent),
                child: child,
              ),
            ],
          );
        },
      ),
    );
  }
}

class SettingsToggle extends StatelessWidget {
  const SettingsToggle({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      title: title,
      subtitle: subtitle,
      icon: icon,
      onTap: () => onChanged(!value),
      semanticToggled: value,
      trailing: ExcludeFocus(
        child: IgnorePointer(
          child: ExcludeSemantics(child: _SettingsSwitch(value: value)),
        ),
      ),
    );
  }
}

/// Custom pill switch so the control stays compact and matches the dark
/// broadcast chrome on every platform.
class _SettingsSwitch extends StatelessWidget {
  const _SettingsSwitch({required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return AnimatedContainer(
      duration: Motion.base,
      curve: Motion.emphasized,
      width: 46,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: value
              ? [palette.buttonEnd, palette.button]
              : [AppColors.surfaceHigh, AppColors.surfaceElevated],
        ),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(
          color: value
              ? Colors.white.withValues(alpha: 0.18)
              : AppColors.borderStrong,
        ),
        boxShadow: value
            ? [
                BoxShadow(
                  color: palette.button.withValues(alpha: 0.38),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: AnimatedAlign(
        duration: Motion.base,
        curve: Motion.emphasized,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: value ? palette.onButton : AppColors.textMuted,
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsChipGroup<T> extends StatelessWidget {
  const SettingsChipGroup({
    super.key,
    required this.values,
    required this.labelFor,
    required this.selected,
    required this.onSelected,
    this.iconFor,
  });

  final List<T> values;
  final String Function(T value) labelFor;
  final IconData? Function(T value)? iconFor;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final value in values)
          _SettingsChip(
            label: labelFor(value),
            icon: iconFor?.call(value),
            selected: value == selected,
            onSelect: () => onSelected(value),
          ),
      ],
    );
  }
}

class _SettingsChip extends StatelessWidget {
  const _SettingsChip({
    required this.label,
    required this.selected,
    required this.onSelect,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return FocusableCard(
      onSelect: onSelect,
      borderRadius: Radii.sm,
      scale: 1.03,
      semanticLabel: label,
      semanticToggled: selected,
      child: AnimatedContainer(
        duration: Motion.base,
        curve: Motion.emphasized,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette.primary.withValues(alpha: 0.28),
                    palette.primaryDeep.withValues(alpha: 0.55),
                  ],
                )
              : null,
          color: selected
              ? null
              : AppColors.surfaceElevated.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: selected
                ? palette.primary.withValues(alpha: 0.8)
                : AppColors.border,
            width: selected ? 1.4 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected
                    ? palette.primaryBright
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? palette.primaryBright
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final palette = AppPaletteTheme.of(context);
  final accent = destructive ? AppColors.danger : palette.primary;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.xl),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
      titlePadding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, 0),
      contentPadding: const EdgeInsets.fromLTRB(
        Space.xl,
        Space.md,
        Space.xl,
        Space.sm,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        Space.xl,
        Space.sm,
        Space.xl,
        Space.xl,
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(Radii.sm),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Icon(
              destructive
                  ? Icons.warning_amber_rounded
                  : Icons.help_outline_rounded,
              size: 19,
              color: accent,
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              title,
              style: Theme.of(dialogContext).textTheme.headlineSmall,
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: Theme.of(dialogContext).textTheme.bodyMedium
            ?.copyWith(color: AppColors.textSecondary, height: 1.45),
      ),
      actions: [
        TextButton(
          autofocus: destructive,
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FocusableCard(
          onSelect: () => Navigator.of(dialogContext).pop(true),
          borderRadius: Radii.sm,
          autofocus: !destructive,
          semanticLabel: confirmLabel,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: destructive ? null : palette.buttonGradient,
              color: destructive ? AppColors.danger : null,
              borderRadius: BorderRadius.circular(Radii.sm),
              boxShadow: destructive
                  ? null
                  : [
                      BoxShadow(
                        color: palette.button.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: Text(
              confirmLabel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: destructive ? Colors.white : palette.onButton,
              ),
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
