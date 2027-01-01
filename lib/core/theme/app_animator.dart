import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Restrained motion helpers built purely on Flutter primitives.
///
/// Every helper respects both the platform accessibility setting
/// (`MediaQuery.disableAnimations`) and app-level `reduceMotion` preferences.
abstract final class AppAnimator {
  static const Duration instant = Motion.instant;
  static const Duration fast = Motion.fast;
  static const Duration normal = Motion.base;
  static const Duration slow = Motion.slow;
  static const Duration overlay = Motion.overlay;

  static const Curve standard = Motion.curve;
  static const Curve emphasized = Motion.emphasized;
  static const Curve exit = Motion.exit;

  static bool prefersReducedMotion(
    BuildContext context, {
    bool reduceMotion = false,
  }) =>
      reduceMotion || (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  static Duration duration(
    BuildContext context,
    Duration base, {
    bool reduceMotion = false,
  }) => prefersReducedMotion(context, reduceMotion: reduceMotion)
      ? Duration.zero
      : base;

  /// Quiet opacity transition for transient HUDs and content mode switches.
  static Widget fadeTransition(Widget child, Animation<double> animation) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: standard,
      reverseCurve: exit,
    );
    return FadeTransition(opacity: curved, child: child);
  }
}
