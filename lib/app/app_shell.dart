import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/app_layout.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/focusable_card.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _contentKey = GlobalKey();
  final _railNodes = List.generate(
    _destinations.length,
    (index) => FocusNode(
      debugLabel: 'rail-${_destinations[index].label.toLowerCase()}',
    ),
  );
  final _bottomNodes = List.generate(
    _destinations.length,
    (index) => FocusNode(
      debugLabel: 'bottom-${_destinations[index].label.toLowerCase()}',
    ),
  );

  static const _destinations = [
    _Destination('Home', Icons.home_outlined, Icons.home_rounded),
    _Destination('Live', Icons.live_tv_outlined, Icons.live_tv_rounded),
    _Destination('Search', Icons.search_rounded, Icons.search_rounded),
    _Destination(
      'Saved',
      Icons.favorite_border_rounded,
      Icons.favorite_rounded,
    ),
    _Destination('Settings', Icons.settings_outlined, Icons.settings_rounded),
  ];

  @override
  void dispose() {
    for (final node in _railNodes) {
      node.dispose();
    }
    for (final node in _bottomNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _focusRail() {
    final index = widget.navigationShell.currentIndex;
    if (index < 0 || index >= _railNodes.length) return;
    _railNodes[index].requestFocus();
  }

  void _focusContent() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null) return;
    primary.focusInDirection(TraversalDirection.right);
  }

  bool _isInContent(BuildContext context) {
    final contentContext = _contentKey.currentContext;
    if (contentContext == null) return false;
    if (context == contentContext) return true;
    var inside = false;
    context.visitAncestorElements((element) {
      if (element == contentContext) {
        inside = true;
        return false;
      }
      return true;
    });
    return inside;
  }

  bool _isOnstage(BuildContext context) {
    var onstage = true;
    context.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget is Offstage && widget.offstage) {
        onstage = false;
        return false;
      }
      return true;
    });
    return onstage;
  }

  KeyEventResult _handleContentKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.arrowLeft) {
      return KeyEventResult.ignored;
    }
    final primary = FocusManager.instance.primaryFocus;
    final primaryContext = primary?.context;
    if (primary == null || primaryContext == null) {
      return KeyEventResult.ignored;
    }
    if (primaryContext.widget is EditableText ||
        primaryContext.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    primary.focusInDirection(TraversalDirection.left);
    scheduleMicrotask(() {
      if (!mounted) return;
      final after = FocusManager.instance.primaryFocus;
      final afterContext = after?.context;
      if (after == null ||
          after == primary ||
          afterContext == null ||
          !_isInContent(afterContext) ||
          !_isOnstage(afterContext)) {
        _focusRail();
      }
    });
    return KeyEventResult.handled;
  }

  void _go(BuildContext context, int index) {
    final restoreNode = _railNodes.any((node) => node.hasFocus)
        ? _railNodes[index]
        : (_bottomNodes.any((node) => node.hasFocus)
              ? _bottomNodes[index]
              : null);
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
    if (restoreNode == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || restoreNode.context == null) return;
        final primary = FocusManager.instance.primaryFocus;
        if (primary == null || primary is FocusScopeNode) {
          restoreNode.requestFocus();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final wide = layout.isWide;
    final index = widget.navigationShell.currentIndex;
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: wide ? _handleContentKey : null,
        child: Row(
          children: [
            if (wide)
              _NavigationRail(
                currentIndex: index,
                focusNodes: _railNodes,
                onExitRight: _focusContent,
                onSelect: (index) => _go(context, index),
              ),
            Expanded(key: _contentKey, child: widget.navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : _BottomBar(
              currentIndex: index,
              focusNodes: _bottomNodes,
              onSelect: (index) => _go(context, index),
            ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _NavigationRail extends StatelessWidget {
  const _NavigationRail({
    required this.currentIndex,
    required this.onSelect,
    required this.focusNodes,
    required this.onExitRight,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<FocusNode> focusNodes;
  final VoidCallback onExitRight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.brightness == Brightness.dark;
    return Container(
      width: 84,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C0C10) : colors.surface,
        border: Border(
          right: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 620;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: compact ? Space.lg : Space.xxl,
                          bottom: compact ? Space.md : Space.xl,
                        ),
                        child: const BrandMark(showWordmark: false, size: 28),
                      ),
                      for (
                        var index = 0;
                        index < _AppShellState._destinations.length;
                        index++
                      )
                        _RailItem(
                          destination: _AppShellState._destinations[index],
                          selected: currentIndex == index,
                          compact: compact,
                          onSelect: () => onSelect(index),
                          focusNode: focusNodes[index],
                          onExitRight: onExitRight,
                        ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.selected,
    required this.onSelect,
    required this.onExitRight,
    this.focusNode,
    this.compact = false,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onExitRight;
  final FocusNode? focusNode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = context.accentColor;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Space.xs,
        vertical: compact ? 2 : Space.xs,
      ),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.arrowRight) {
            onExitRight();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: FocusableCard(
          focusNode: focusNode,
          onSelect: onSelect,
          borderRadius: Radii.md,
          semanticLabel: destination.label,
          semanticToggled: selected,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            decoration: BoxDecoration(
              color: selected ? context.accentContainerColor : null,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: selected ? accent : colors.textMuted,
                ),
                const SizedBox(height: 4),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.textPrimary : colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.currentIndex,
    required this.onSelect,
    required this.focusNodes,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<FocusNode> focusNodes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.brightness == Brightness.dark;
    final count = _AppShellState._destinations.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C0C10) : colors.surface,
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.07),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (var index = 0; index < count; index++)
                Expanded(
                  child: _BottomItem(
                    destination: _AppShellState._destinations[index],
                    selected: currentIndex == index,
                    focusNode: focusNodes[index],
                    onSelect: () => onSelect(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.destination,
    required this.selected,
    required this.onSelect,
    required this.focusNode,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onSelect;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = context.accentColor;
    return FocusableCard(
      onSelect: onSelect,
      focusNode: focusNode,
      borderRadius: Radii.sm,
      semanticLabel: destination.label,
      semanticToggled: selected,
      child: SizedBox(
        width: double.infinity,
        height: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 22,
              color: selected ? accent : colors.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                height: 1.1,
                color: selected ? accent : colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
