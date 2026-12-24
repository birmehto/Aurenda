import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// The single focus primitive used across Aurenda.
///
/// It renders a visible amber tally ring, nudges the surface slightly, scrolls
/// itself into view, and activates on touch, Enter/Space and the Android TV
/// D-pad centre key.
class FocusableCard extends StatefulWidget {
  const FocusableCard({
    super.key,
    required this.child,
    required this.onSelect,
    this.onFocusChange,
    this.borderRadius = Radii.md,
    this.autofocus = false,
    this.scale = 1.012,
    this.focusNode,
    this.semanticLabel,
    this.semanticToggled,
    this.enabled = true,
    this.focusBorderColor,
    this.showIdleBorder = true,
    this.showFocusRing = true,
  });

  final Widget child;
  final VoidCallback? onSelect;
  final ValueChanged<bool>? onFocusChange;
  final double borderRadius;
  final bool autofocus;
  final double scale;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final bool? semanticToggled;
  final bool enabled;

  /// Border colour when focused. Defaults to the active palette primary.
  final Color? focusBorderColor;

  /// Whether a faint hairline is drawn while unfocused. Disable for items
  /// inside a navigation bar where the bar itself provides the surface.
  final bool showIdleBorder;

  /// Whether to paint the outer focus border & glow on keyboard/D-pad focus.
  /// Disable for controls that already render their own selected state.
  final bool showFocusRing;

  @override
  State<FocusableCard> createState() => _FocusableCardState();
}

class _FocusableCardState extends State<FocusableCard> {
  late FocusNode _node =
      widget.focusNode ?? FocusNode(debugLabel: 'FocusableCard');
  bool _ownsNode = false;
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;
  bool _pointerFocus = false;

  @override
  void initState() {
    super.initState();
    _ownsNode = widget.focusNode == null;
    _node.addListener(_handleFocus);
    FocusManager.instance.addHighlightModeListener(_handleHighlightMode);
  }

  void _handleHighlightMode(FocusHighlightMode mode) {
    if (!mounted) return;
    if (mode == FocusHighlightMode.traditional) {
      if (_pointerFocus) setState(() => _pointerFocus = false);
    } else if (_focused) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(FocusableCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _node.removeListener(_handleFocus);
      if (_ownsNode) _node.dispose();
      _node = widget.focusNode ?? FocusNode(debugLabel: 'FocusableCard');
      _ownsNode = widget.focusNode == null;
      _node.addListener(_handleFocus);
    }
  }

  void _handleFocus() {
    if (!mounted) return;
    final focused = _node.hasFocus;
    if (focused == _focused) return;
    setState(() {
      _focused = focused;
      if (!focused) _pointerFocus = false;
    });
    widget.onFocusChange?.call(focused);
    if (focused && !_pointerFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_node.hasFocus) return;
        final position = context.findRenderObject();
        if (position == null) return;
        Scrollable.ensureVisible(
          context,
          alignment: 0.55,
          duration: const Duration(milliseconds: 180),
          curve: Motion.curve,
        );
      });
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _activate();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _activate() {
    if (!widget.enabled) return;
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      HapticFeedback.selectionClick();
    }
    widget.onSelect?.call();
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_handleHighlightMode);
    _node.removeListener(_handleFocus);
    if (_ownsNode) _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onSelect != null;
    final traditionalFocus =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final highlighted =
        widget.showFocusRing && _focused && !_pointerFocus && traditionalFocus;
    final primaryColor =
        widget.focusBorderColor ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      button: interactive,
      toggled: widget.semanticToggled,
      label: widget.semanticLabel,
      child: Focus(
        focusNode: _node,
        autofocus: widget.autofocus,
        canRequestFocus: interactive,
        onKeyEvent: _onKey,
        child: MouseRegion(
          cursor: interactive
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) {
              if (!interactive) return;
              setState(() {
                _pressed = true;
                _pointerFocus = true;
              });
              // Keep keyboard/D-pad focus in sync with the last touched card
              // so a hybrid pointer + keyboard session continues from here.
              if (!_node.hasFocus) _node.requestFocus();
            },
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: _activate,
            child: AnimatedScale(
              scale: _pressed ? 0.985 : (highlighted ? widget.scale : 1),
              duration: _pressed ? Motion.instant : Motion.fast,
              curve: Motion.emphasized,
              child: AnimatedContainer(
                duration: Motion.fast,
                curve: Motion.emphasized,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: highlighted
                      ? [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.14),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : const [],
                ),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      child: widget.child,
                    ),
                    // Crisp, flat tonal hover tint (no blurry glow halo).
                    if (interactive)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: Motion.instant,
                            curve: Motion.curve,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                widget.borderRadius,
                              ),
                              color: _hovered && !highlighted
                                  ? Colors.white.withValues(alpha: 0.055)
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                    // Soft directional wash only for keyboard / D-pad focus.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: Motion.base,
                          curve: Motion.emphasized,
                          opacity: highlighted ? 1 : 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                widget.borderRadius,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  primaryColor.withValues(alpha: 0.14),
                                  Colors.transparent,
                                  primaryColor.withValues(alpha: 0.06),
                                ],
                                stops: const [0, 0.55, 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedContainer(
                          duration: Motion.fast,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              widget.borderRadius,
                            ),
                            border: Border.all(
                              color: highlighted
                                  ? primaryColor
                                  : (_hovered && interactive
                                        ? Colors.white.withValues(alpha: 0.18)
                                        : (widget.showIdleBorder
                                              ? AppColors.border
                                              : Colors.transparent)),
                              width: highlighted ? 2 : 1,
                              strokeAlign: BorderSide.strokeAlignInside,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A compact icon button with the same focus behaviour, used in bars and
/// player overlays.
class FocusIconButton extends StatelessWidget {
  const FocusIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.autofocus = false,
    this.size = 44,
    this.dense = false,
    this.focusNode,
    this.circular = false,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final bool autofocus;
  final double size;
  final bool dense;
  final FocusNode? focusNode;
  final bool circular;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final radius = circular ? size / 2 : Radii.md;
    return Tooltip(
      message: tooltip ?? '',
      child: FocusableCard(
        onSelect: onPressed,
        autofocus: autofocus,
        focusNode: focusNode,
        borderRadius: radius,
        semanticLabel: tooltip,
        scale: 1.04,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dense
                ? Colors.transparent
                : AppColors.surfaceElevated.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            icon,
            size: size * 0.45,
            color: iconColor ?? AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
