import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/public_playlists.dart';
import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/device_profile.dart';
import '../../../../core/widgets/focusable_card.dart';

/// Centered searchable picker dialog used to select a public directory region
/// or category without pulling up a bottom sheet.
Future<PublicPlaylistOption?> showPlaylistOptionSheet(
  BuildContext context, {
  required String title,
  required String searchHint,
  required List<PublicPlaylistOption> options,
  required String selectedCode,
}) {
  return showGeneralDialog<PublicPlaylistOption>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: 0.68),
    transitionDuration: AppAnimator.duration(context, AppAnimator.overlay),
    pageBuilder: (context, animation, secondary) => SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Space.lg,
            Space.lg,
            Space.lg,
            Space.lg + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Material(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(Radii.xl),
            clipBehavior: Clip.antiAlias,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.xl),
                border: Border.all(color: AppColors.borderStrong),
                boxShadow: Elevation.sheet,
              ),
              child: _OptionPickerDialog(
                title: title,
                searchHint: searchHint,
                options: options,
                selectedCode: selectedCode,
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, secondary, child) =>
        AppAnimator.hudTransition(child, animation, beginScale: 0.95),
  );
}

class _OptionPickerDialog extends StatefulWidget {
  const _OptionPickerDialog({
    required this.title,
    required this.searchHint,
    required this.options,
    required this.selectedCode,
  });

  final String title;
  final String searchHint;
  final List<PublicPlaylistOption> options;
  final String selectedCode;

  @override
  State<_OptionPickerDialog> createState() => _OptionPickerDialogState();
}

class _OptionPickerDialogState extends State<_OptionPickerDialog> {
  final _search = TextEditingController();
  final _firstOptionNode = FocusNode(debugLabel: 'option-first');
  final _selectedOptionNode = FocusNode(debugLabel: 'option-selected');
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _firstOptionNode.dispose();
    _selectedOptionNode.dispose();
    super.dispose();
  }

  List<PublicPlaylistOption> get _visible {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.options;
    return widget.options
        .where((option) => option.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = _visible;
    final isTelevision = DeviceProfileScope.of(context).isTelevision;
    final selectedIndex = visible.indexWhere(
      (option) => option.code == widget.selectedCode,
    );
    final focusIndex = visible.isEmpty
        ? -1
        : (selectedIndex >= 0 ? selectedIndex : 0);
    final focusNode = selectedIndex >= 0
        ? _selectedOptionNode
        : _firstOptionNode;
    final maxHeight = (MediaQuery.sizeOf(context).height * 0.68).clamp(
      280.0,
      540.0,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 460, maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.xl,
              Space.lg,
              Space.md,
              Space.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${visible.length} ${visible.length == 1 ? 'option' : 'options'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                FocusIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  size: 38,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.md),
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.arrowDown) {
                  if (focusNode.context != null) {
                    focusNode.requestFocus();
                  } else {
                    FocusManager.instance.primaryFocus?.nextFocus();
                  }
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: _search,
                autofocus: !isTelevision,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, size: 16),
                          color: AppColors.textMuted,
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.xxl),
                    child: Text(
                      'No matches for “${_query.trim()}”',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      vertical: Space.sm,
                      horizontal: Space.md,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final option = visible[index];
                      final selected = option.code == widget.selectedCode;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: _OptionTile(
                          label: option.name,
                          selected: selected,
                          focusNode: index == focusIndex ? focusNode : null,
                          autofocus: isTelevision && index == focusIndex,
                          onSelect: () => Navigator.of(context).pop(option),
                        ).appStagger(index, beginY: 0.04),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onSelect,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelect;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPaletteTheme.of(context);
    return FocusableCard(
      onSelect: onSelect,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: Radii.sm,
      scale: 1.01,
      semanticLabel: selected ? '$label, selected' : label,
      showIdleBorder: false,
      child: AnimatedContainer(
        duration: Motion.fast,
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? palette.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: selected
                ? palette.primary.withValues(alpha: 0.32)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check_rounded, size: 18, color: palette.primaryBright),
          ],
        ),
      ),
    );
  }
}
