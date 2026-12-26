import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/application/settings_controller.dart';
import '../../core/logging/app_logger.dart';
import '../../core/theme/app_animator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/app_layout.dart';
import '../../core/widgets/ambient_backdrop.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/focusable_card.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _logger = AppLogger('nav');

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
    // Left/right inside a text field belongs to the caret, not navigation.
    if (primaryContext.widget is EditableText ||
        primaryContext.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    // Try a normal directional move inside the active content first. Only when
    // the content has nothing further left does focus step onto the rail.
    // Focus changes are applied in a microtask, so inspect the result after the
    // pending move has been committed.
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

  void _go(BuildContext context, int index) {
    _logger.debug('Tab selected', _destinations[index].label);
    // A keyboard/D-pad activation should keep a visible focus target. If the
    // new branch has no autofocus of its own, focus would otherwise fall back
    // to the route's bare focus scope.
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
    // The new branch route requests focus one frame after it builds, so wait
    // another frame before restoring navigation focus.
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
    final reduceMotion = ref.watch(
      settingsProvider.select((settings) => settings.reduceMotion),
    );
    return AmbientBackdrop(
      animate: !reduceMotion,
      child: Scaffold(
        backgroundColor: Colors.transparent,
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
              Expanded(
                key: _contentKey,
                child: _BranchFade(index: index, child: widget.navigationShell),
              ),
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
    return Container(
      width: 96,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF5111A27), Color(0xEB070B12)],
        ),
        border: const Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Short landscape windows and TV panels need the navigation to
            // stay on screen without clipping the version label out of reach.
            final compact = constraints.maxHeight < 620;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: compact ? 26 : 44,
                          bottom: compact ? 16 : 26,
                        ),
                        child: const BrandMark(showWordmark: false, size: 38),
                      ),
                      SizedBox(height: compact ? Space.sm : Space.md),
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
                      Padding(
                        padding: EdgeInsets.only(bottom: compact ? 20 : 40),
                        child: const Text(
                          'v1.0',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ),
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
    final palette = AppPaletteTheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: compact ? 3 : 5),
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
          scale: 1.02,
          semanticLabel: destination.label,
          showIdleBorder: false,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: compact ? 4 : 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: Motion.fast,
                  curve: Motion.emphasized,
                  width: 48,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: selected
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              palette.primary.withValues(alpha: 0.26),
                              palette.primaryDeep.withValues(alpha: 0.36),
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(
                      color: selected
                          ? palette.primary.withValues(alpha: 0.38)
                          : Colors.transparent,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: palette.primary.withValues(alpha: 0.20),
                              blurRadius: 14,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 21,
                    color: selected
                        ? palette.primaryBright
                        : AppColors.textMuted,
                  ),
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
                    letterSpacing: 0.1,
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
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
    final count = _AppShellState._destinations.length;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 28,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xF20D121B), Color(0xFA070B12)],
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 66,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slot = constraints.maxWidth / count;
                    return Stack(
                      children: [
                        Row(
                          children: [
                            for (var index = 0; index < count; index++)
                              Expanded(
                                child: _BottomItem(
                                  destination:
                                      _AppShellState._destinations[index],
                                  selected: currentIndex == index,
                                  focusNode: focusNodes[index],
                                  onSelect: () => onSelect(index),
                                ),
                              ),
                          ],
                        ),
                        AnimatedPositioned(
                          duration: Motion.slow,
                          curve: Motion.emphasized,
                          top: 0,
                          left: slot * currentIndex + slot * 0.29,
                          width: slot * 0.42,
                          height: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: AppPaletteTheme.of(context)
                                  .signalGradient,
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(Radii.pill),
                              ),
                            ),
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
    final palette = AppPaletteTheme.of(context);
    return FocusableCard(
      onSelect: onSelect,
      focusNode: focusNode,
      borderRadius: Radii.pill,
      scale: 1.02,
      semanticLabel: destination.label,
      showIdleBorder: false,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Motion.overlay,
              curve: Motion.emphasized,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? palette.primary.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(
                  color: selected
                      ? palette.primary.withValues(alpha: 0.34)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: 22,
                color: selected ? palette.primaryBright : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedDefaultTextStyle(
              duration: Motion.base,
              curve: Motion.emphasized,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: 0.1,
                height: 1,
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
              ),
              child: Text(destination.label, maxLines: 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short fade when the tab changes, without remounting the branch stacks so
/// scroll positions and loaded catalogues survive the switch.
class _BranchFade extends StatefulWidget {
  const _BranchFade({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_BranchFade> createState() => _BranchFadeState();
}

class _BranchFadeState extends State<_BranchFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );
  late final Animation<double> _fade = Tween<double>(
    begin: 0.35,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.012),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Motion.emphasized));
  late final Animation<double> _scale = Tween<double>(
    begin: 0.994,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Motion.emphasized));

  @override
  void didUpdateWidget(covariant _BranchFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (AppAnimator.prefersReducedMotion(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(
      position: _slide,
      child: ScaleTransition(scale: _scale, child: widget.child),
    ),
  );
}
