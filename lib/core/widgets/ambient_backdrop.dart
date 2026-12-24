import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// The living canvas behind every screen.
///
/// Two very low-alpha light sources — a warm amber high on the left and a cool
/// midnight blue low on the right — drift against the near-black background.
/// The movement is slow enough to be felt rather than watched, and the whole
/// layer stops when the platform (or the app's own Reduce motion setting) asks
/// for stillness.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({
    super.key,
    required this.child,
    this.animate = true,
    this.intensity = 1,
  });

  final Widget child;
  final bool animate;

  /// Multiplies the light alpha. 1 is the app default; the connect screen uses
  /// a slightly stronger wash to introduce the brand.
  final double intensity;

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.ambient,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.animate || reduce) {
      _controller.stop();
      _controller.value = 0.42;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPaletteTheme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              // The light drifts slowly, so quantising to ~20 fps keeps the
              // GPU cost of the full-screen gradients negligible while the
              // movement still reads as continuous.
              final step = (_controller.value * 680).round() / 680;
              return CustomPaint(
                painter: _AmbientPainter(
                  progress: step,
                  intensity: widget.intensity,
                  warm: palette.ambientWarm,
                  cool: palette.ambientCool,
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter({
    required this.progress,
    required this.intensity,
    required this.warm,
    required this.cool,
  });

  final double progress;
  final double intensity;
  final Color warm;
  final Color cool;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final drift = math.sin(progress * math.pi) * 0.06;
    final lift = math.cos(progress * math.pi) * 0.04;

    canvas.drawRect(rect, Paint()..color = AppColors.background);

    // Primary key light, high and left.
    _radial(
      canvas,
      center: Offset(size.width * (0.12 + drift), size.height * (0.02 + lift)),
      radius: size.longestSide * 0.72,
      color: warm.withValues(alpha: 0.085 * intensity),
    );

    // Secondary fill from the lower right balances the key light.
    _radial(
      canvas,
      center: Offset(
        size.width * (0.94 - drift * 0.7),
        size.height * (0.72 - lift),
      ),
      radius: size.longestSide * 0.62,
      color: cool.withValues(alpha: 0.055 * intensity),
    );

    // A softer low-left accent beat.
    _radial(
      canvas,
      center: Offset(
        size.width * (0.05 + drift * 0.4),
        size.height * (0.9 + lift * 0.5),
      ),
      radius: size.shortestSide * 0.66,
      color: warm.withValues(alpha: 0.035 * intensity),
    );

    // Vignette: keeps the centre of the screen the brightest place to look.
    final vignette = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.18),
        radius: 1.18,
        colors: [
          Colors.transparent,
          AppColors.background.withValues(alpha: 0.05),
          AppColors.background.withValues(alpha: 0.72),
        ],
        stops: const [0.42, 0.78, 1],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);

    // A one-pixel highlight along the very top edge reads as a screen bezel.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 1),
      Paint()..color = Colors.white.withValues(alpha: 0.035),
    );
  }

  void _radial(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final circle = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: const [0, 1],
      ).createShader(circle);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_AmbientPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.intensity != intensity ||
      oldDelegate.warm != warm ||
      oldDelegate.cool != cool;
}
