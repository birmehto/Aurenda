import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/public_playlists.dart';
import '../../../../core/theme/app_animator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/device_profile.dart';
import '../../../../core/widgets/focusable_card.dart';

/// Centered searchable picker dialog for public directory region or category.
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
    barrierColor: Colors.black.withValues(alpha: 0.56),
    transitionDuration: AppAnimator.duration(context, Motion.overlay),
    pageBuilder: (context, animation, secondary) {
      final colors = context.colors;
      return SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              Space.lg,
              Space.lg,
              Space.lg,
              Space.lg + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(Radii.lg),
              clipBehavior: Clip.antiAlias,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.lg),
                  border: Border.all(color: colors.borderStrong),
                  boxShadow: Elevation.overlay,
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
      );
    },
    transitionBuilder: (context, animation, secondary, child) =>
        AppAnimator.fadeTransition(child, animation),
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
    final colors = context.colors;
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
      constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.md,
              Space.xs,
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
                      Text(
                        '${visible.length} ${visible.length == 1 ? 'option' : 'options'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: colors.textMuted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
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
                style: TextStyle(fontSize: 14, color: colors.textPrimary),
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, size: 16),
                          color: colors.textMuted,
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: colors.border),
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
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: Space.xs),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: colors.border,
                      indent: Space.lg,
                      endIndent: Space.lg,
                    ),
                    itemBuilder: (context, index) {
                      final option = visible[index];
                      final selected = option.code == widget.selectedCode;
                      return FocusableCard(
                        onSelect: () => Navigator.of(context).pop(option),
                        focusNode: index == focusIndex ? focusNode : null,
                        autofocus: isTelevision && index == focusIndex,
                        borderRadius: 0,
                        semanticLabel: selected
                            ? '${option.name}, selected'
                            : option.name,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.lg,
                            vertical: Space.sm,
                          ),
                          color: selected ? context.accentContainerColor : null,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  option.name,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 14.5,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: context.accentColor,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
