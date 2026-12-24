import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_info.dart';
import '../../application/settings_controller.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/app_layout.dart';
import '../../../../core/widgets/ambient_backdrop.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/focusable_card.dart';
import '../../../../core/widgets/page_header.dart';
import '../widgets/settings_widgets.dart';

/// Diagnostics viewer: the recent events written through `AppLogger`, newest
/// first, with level filters, clipboard export and a clear action.
class LogViewerScreen extends ConsumerStatefulWidget {
  const LogViewerScreen({super.key});

  @override
  ConsumerState<LogViewerScreen> createState() => _LogViewerScreenState();
}

class _LogViewerScreenState extends ConsumerState<LogViewerScreen> {
  AppLogLevel? _filter;

  List<AppLogEntry> _visible(List<AppLogEntry> entries) {
    final filter = _filter;
    if (filter == null) return entries;
    return entries.where((entry) => entry.level == filter).toList();
  }

  Future<void> _copy(List<AppLogEntry> visible, List<AppLogEntry> all) async {
    final filter = _filter;
    final header = [
      '${AppInfo.name} diagnostics log',
      'Version ${AppInfo.version} (${AppInfo.buildNumber})',
      'Exported ${DateTime.now().toLocal()}',
      filter == null
          ? '${visible.length} of ${all.length} events, newest first'
          : '${filter.filterLabel} only · ${visible.length} of ${all.length} events',
    ].join('\n');
    await Clipboard.setData(
      ClipboardData(
        text: AppLog.instance.exportText(entries: visible, header: header),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          visible.isEmpty
              ? 'Nothing to copy'
              : 'Copied ${visible.length} ${visible.length == 1 ? 'event' : 'events'}',
        ),
      ),
    );
  }

  Future<void> _clear() async {
    final confirmed = await confirmAction(
      context,
      title: 'Clear the log?',
      message: 'Every recorded event is removed from this screen and from the log file on the device.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    AppLog.instance.clear();
    setState(() => _filter = null);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Diagnostics log cleared')));
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final reduceMotion = ref.watch(
      settingsProvider.select((settings) => settings.reduceMotion),
    );
    return AmbientBackdrop(
      intensity: 0.8,
      animate: !reduceMotion,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: ListenableBuilder(
                listenable: AppLog.instance,
                builder: (context, _) {
                  final all = AppLog.instance.entriesNewestFirst;
                  final visible = _visible(all);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Toolbar(
                        onBack: () => Navigator.of(context).maybePop(),
                        onCopy: () => _copy(visible, all),
                        onClear: all.isEmpty ? null : _clear,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          layout.gutter,
                          0,
                          layout.gutter,
                          Space.md,
                        ),
                        child: PageHeader(
                          title: 'Diagnostics log',
                          subtitle: 'Recent app events and errors. Credentials and full stream URLs are never recorded.',
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: layout.gutter,
                        ),
                        child: _FilterBar(
                          counts: {
                            for (final level in AppLogLevel.values)
                              level: all
                                  .where((entry) => entry.level == level)
                                  .length,
                          },
                          total: all.length,
                          selected: _filter,
                          onSelect: (level) => setState(() => _filter = level),
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      Expanded(
                        child: visible.isEmpty
                            ? EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: _filter == null
                                    ? 'No events yet'
                                    : 'Nothing at this level',
                                message: _filter == null
                                    ? 'As you browse and watch channels, app events appear here.'
                                    : 'Switch back to All to see the rest of the log.',
                                actionLabel: _filter == null
                                    ? null
                                    : 'Show all',
                                onAction: _filter == null
                                    ? null
                                    : () => setState(() => _filter = null),
                              )
                            : ListView.separated(
                                padding: EdgeInsets.fromLTRB(
                                  layout.gutter,
                                  0,
                                  layout.gutter,
                                  Space.huge,
                                ),
                                itemCount: visible.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: Space.sm),
                                itemBuilder: (context, index) =>
                                    _LogRow(entry: visible[index]),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.onBack,
    required this.onCopy,
    required this.onClear,
  });

  final VoidCallback onBack;
  final VoidCallback onCopy;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        layout.gutter,
        Space.md,
        layout.gutter,
        Space.md,
      ),
      child: Row(
        children: [
          FocusableCard(
            onSelect: onBack,
            borderRadius: Radii.pill,
            semanticLabel: 'Back',
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: AppColors.chipIdle,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const Spacer(),
          _ToolbarAction(
            icon: Icons.copy_all_rounded,
            label: 'Copy',
            onPressed: onCopy,
            autofocus: true,
          ),
          const SizedBox(width: Space.sm),
          _ToolbarAction(
            icon: Icons.delete_sweep_outlined,
            label: 'Clear',
            onPressed: onClear,
            destructive: true,
          ),
        ],
      ),
    );
  }
}

class _ToolbarAction extends StatelessWidget {
  const _ToolbarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.autofocus = false,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool autofocus;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = !enabled
        ? AppColors.textFaint
        : destructive
        ? AppColors.danger
        : AppColors.textPrimary;
    return FocusableCard(
      onSelect: onPressed,
      autofocus: autofocus,
      enabled: enabled,
      borderRadius: Radii.pill,
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: destructive && enabled
                ? AppColors.danger.withValues(alpha: 0.3)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.counts,
    required this.total,
    required this.selected,
    required this.onSelect,
  });

  final Map<AppLogLevel, int> counts;
  final int total;
  final AppLogLevel? selected;
  final ValueChanged<AppLogLevel?> onSelect;

  @override
  Widget build(BuildContext context) {
    final filters = <AppLogLevel?>[null, ...AppLogLevel.values];
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final level in filters)
          _FilterChip(
            label: level == null ? 'All' : level.filterLabel,
            count: level == null ? total : counts[level] ?? 0,
            color: level == null
                ? AppPaletteTheme.of(context).primary
                : _levelColor(level),
            selected: selected == level,
            onSelect: () => onSelect(level),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return FocusableCard(
      onSelect: onSelect,
      borderRadius: Radii.pill,
      scale: 1.03,
      semanticLabel: '$label, $count ${count == 1 ? 'event' : 'events'}',
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.emphasized,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.14)
              : AppColors.surfaceElevated.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.55) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.55),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? color : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: selected
                    ? color.withValues(alpha: 0.85)
                    : AppColors.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry});

  final AppLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _levelColor(entry.level);
    final detail = entry.detail;
    return Semantics(
      label: '${entry.level.label} ${entry.tag}: ${entry.message}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, Space.md, Space.md, Space.md),
        decoration: BoxDecoration(
          gradient: AppColors.surfaceLift,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: detail == null ? 46 : 64,
              margin: const EdgeInsets.only(right: Space.md),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color, color.withValues(alpha: 0.15)],
                ),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(Radii.xs),
                        ),
                        child: Text(
                          entry.level.label,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          entry.tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.textFaint,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Text(
                        entry.clock,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: AppColors.textFaint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entry.message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: entry.level == AppLogLevel.error
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: Space.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(Radii.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        detail,
                        maxLines: 10,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          height: 1.45,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _levelColor(AppLogLevel level) => switch (level) {
  AppLogLevel.debug => AppColors.textFaint,
  AppLogLevel.info => AppColors.textSecondary,
  AppLogLevel.warning => AppColors.warning,
  AppLogLevel.error => AppColors.danger,
};
