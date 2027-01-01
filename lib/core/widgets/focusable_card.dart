import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// Shared interactive surface supporting touch, mouse hover, keyboard
/// Enter/Space, and Android TV D-pad activation.
///
/// Uses flat tonal hover/press feedback and renders a crisp 2px accent border
/// only in traditional keyboard/D-pad focus mode — no scale bounce or glow.
class FocusableCard extends StatefulWidget {
  const FocusableCard({
    super.key,
    required this.child,
    required this.onSelect,
    this.onFocusChange,
    this.borderRadius = Radii.md,
    this.autofocus = false,
    this.focusNode,
    this.semanticLabel,
    this.semanticToggled,
    this.enabled = true,
    this.focusBorderColor,
    this.showIdleBorder = false,
    this.showFocusRing = true,
    this.scale = 1.0,
  });

  final Widget child;
  final VoidCallback? onSelect;
  final ValueChanged<bool>? onFocusChange;
  final double borderRadius;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final bool? semanticToggled;
  final bool enabled;
  final Color? focusBorderColor;
  final bool showIdleBorder;
  final bool showFocusRing;

  /// Retained for API compatibility; kept subtle or unused in flat surfaces.
  final double scale;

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
          alignment: 0.5,
          duration: Motion.base,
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
    if (!_node.hasFocus) _node.requestFocus();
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
    final colors = context.colors;
    final isDark = context.brightness == Brightness.dark;
    final interactive = widget.enabled && widget.onSelect != null;
    final traditionalFocus =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final highlighted =
        widget.showFocusRing && _focused && !_pointerFocus && traditionalFocus;
    final accent = widget.focusBorderColor ?? context.accentColor;

    final overlayColor = !interactive
        ? Colors.transparent
        : _pressed
        ? (isDark
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.black.withValues(alpha: 0.07))
        : _hovered && !highlighted
        ? (isDark
              ? Colors.white.withValues(alpha: 0.045)
              : Colors.black.withValues(alpha: 0.035))
        : Colors.transparent;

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
            },
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: _activate,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Stack(
                children: [
                  widget.child,
                  if (overlayColor != Colors.transparent)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(color: overlayColor),
                      ),
                    ),
                  if (highlighted || widget.showIdleBorder)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              widget.borderRadius,
                            ),
                            border: Border.all(
                              color: highlighted ? accent : colors.border,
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
    );
  }
}

/// Compact focusable icon button with a minimum 48dp hit target when used in
/// standard bars.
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
    this.backgroundColor,
    this.borderColor,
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
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = circular ? size / 2 : Radii.md;
    final hitSize = size < 40 ? size : 48.0;
    return Tooltip(
      message: tooltip ?? '',
      child: FocusableCard(
        onSelect: onPressed,
        autofocus: autofocus,
        focusNode: focusNode,
        borderRadius: radius,
        semanticLabel: tooltip,
        child: SizedBox(
          width: hitSize,
          height: hitSize,
          child: Center(
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: dense
                  ? null
                  : BoxDecoration(
                      color: backgroundColor ?? colors.surface,
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(color: borderColor ?? colors.border),
                    ),
              child: Icon(
                icon,
                size: size * 0.48,
                color: iconColor ?? colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
