import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/providers.dart';
import '../../core/logging/app_logger.dart';
import '../../core/theme/app_colors.dart';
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
  final _railEntryNode = FocusNode(debugLabel: 'rail-entry');

  @override
  void dispose() {
    _railEntryNode.dispose();
    super.dispose();
  }

  void _focusRail() {
    if (_railEntryNode.context != null) _railEntryNode.requestFocus();
  }

  void _focusContent() {
    final context = _contentKey.currentContext;
    if (context == null) return;
    FocusScope.of(context).focusInDirection(TraversalDirection.right);
  }

  KeyEventResult _handleContentKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.arrowLeft) {
      return KeyEventResult.ignored;
    }
    final box = FocusManager.instance.primaryFocus?.context?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return KeyEventResult.ignored;
    if (box.localToGlobal(Offset.zero).dx > 130) return KeyEventResult.ignored;
    _focusRail();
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
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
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
          onKeyEvent: wide ? _handleContentKey : null,
          child: Row(
            children: [
              if (wide)
                _NavigationRail(
                  currentIndex: index,
                  entryFocusNode: _railEntryNode,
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
    required this.entryFocusNode,
    required this.onExitRight,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final FocusNode entryFocusNode;
  final VoidCallback onExitRight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF20C0E12), Color(0xEA07080A)],
        ),
        border: const Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 44, bottom: 26),
              child: BrandMark(showWordmark: false, size: 36),
            ),
            const SizedBox(height: Space.md),
            for (
              var index = 0;
              index < _AppShellState._destinations.length;
              index++
            )
              _RailItem(
                destination: _AppShellState._destinations[index],
                selected: currentIndex == index,
                onSelect: () => onSelect(index),
                focusNode: currentIndex == index ? entryFocusNode : null,
                onExitRight: onExitRight,
              ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(bottom: 40),
              child: Text(
                'v1.0',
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
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onExitRight;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
          scale: 1.03,
          semanticLabel: destination.label,
          showIdleBorder: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: Motion.base,
                curve: Motion.emphasized,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: selected
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0x30F5B454), Color(0x0CF5B454)],
                        )
                      : const LinearGradient(
                          colors: [Colors.transparent, Colors.transparent],
                        ),
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.24)
                        : Colors.transparent,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.16),
                            blurRadius: 18,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: AnimatedScale(
                  duration: Motion.base,
                  curve: Motion.springSoft,
                  scale: selected ? 1.04 : 1,
                  child: Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 22,
                    color: selected
                        ? AppColors.primaryBright
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                destination.label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  letterSpacing: 0.1,
                  color: selected ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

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
                colors: [Color(0xF20B0D11), Color(0xFA07080A)],
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 64,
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
                              gradient: AppColors.signalGradient,
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(Radii.pill),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.55,
                                  ),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ],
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
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return FocusableCard(
      onSelect: onSelect,
      borderRadius: Radii.pill,
      scale: 1.02,
      showIdleBorder: false,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Motion.overlay,
              curve: Motion.emphasized,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0x30F5B454), Color(0x0CF5B454)],
                      )
                    : null,
                borderRadius: BorderRadius.circular(Radii.pill),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: Motion.overlay,
                curve: Motion.springSoft,
                child: Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: selected
                      ? AppColors.primaryBright
                      : AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 5),
            AnimatedDefaultTextStyle(
              duration: Motion.base,
              curve: Motion.emphasized,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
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
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return;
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
