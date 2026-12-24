import 'package:material_ui/material_ui.dart';

import '../theme/app_animator.dart';

/// A restrained entrance animation powered by [AppAnimator] and
/// `flutter_animate`. Disabled automatically when the platform asks for
/// reduced motion.
class Appear extends StatelessWidget {
  const Appear({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offset = const Offset(0, 0.035),
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    return child.appFadeSlide(
      delay: delay,
      duration: duration,
      beginX: offset.dx,
      beginY: offset.dy,
    );
  }
}
