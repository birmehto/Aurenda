import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/focusable_card.dart';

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
            padding: const EdgeInsets.only(left: 2, bottom: Space.sm),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 3,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    gradient: AppColors.signalGradient,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: AppColors.textMuted),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.surfaceLift,
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 20,
                  offset: Offset(0, 10),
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
                      indent: 16,
                      endIndent: 16,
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
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool autofocus;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: AppColors.chipIdle,
                borderRadius: BorderRadius.circular(Radii.sm),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(
                icon,
                size: 16,
                color: tint ?? AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: Space.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.md), trailing!],
        ],
      ),
    );

    if (onTap == null) return row;
    return FocusableCard(
      onSelect: onTap,
      autofocus: autofocus,
      borderRadius: Radii.lg,
      scale: 1.008,
      showIdleBorder: false,
      child: row,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: AppColors.chipIdle,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.textSecondary),
                ),
                const SizedBox(width: Space.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Padding(
            padding: EdgeInsets.only(left: icon == null ? 0 : 42),
            child: child,
          ),
        ],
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
      trailing: IgnorePointer(
        child: Switch.adaptive(value: value, onChanged: onChanged),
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
  });

  final List<T> values;
  final String Function(T value) labelFor;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return Wrap(
      spacing: Space.sm,
      children: [
        for (final value in values)
          FocusableCard(
            onSelect: () => onSelected(value),
            borderRadius: Radii.sm,
            scale: 1.03,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: value == selected
                    ? AppColors.surfaceHigh
                    : AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(Radii.sm),
                border: Border.all(
                  color: value == selected
                      ? palette.primary.withValues(alpha: 0.65)
                      : AppColors.border,
                ),
              ),
              child: Text(
                labelFor(value),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: value == selected
                      ? palette.primaryBright
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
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
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FocusableCard(
          onSelect: () => Navigator.of(context).pop(true),
          borderRadius: Radii.sm,
          autofocus: true,
          semanticLabel: confirmLabel,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: destructive ? AppColors.danger : palette.button,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Text(
              confirmLabel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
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
