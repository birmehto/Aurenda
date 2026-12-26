import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Centralized animation utility powered by `flutter_animate`.
///
/// Every duration and curve comes from [Motion] tokens, and every helper
/// respects the platform accessibility setting (`MediaQuery.disableAnimations`)
/// and optional app-level `reduceMotion` overrides.
abstract final class AppAnimator {
  /// Standard durations.
  static const Duration instant = Motion.instant;
  static const Duration fast = Motion.fast;
  static const Duration normal = Motion.base;
  static const Duration slow = Motion.slow;
  static const Duration overlay = Motion.overlay;
  static const Duration entrance = Motion.entrance;

  /// Standard curves.
  static const Curve standard = Motion.curve;
  static const Curve emphasized = Motion.emphasized;
  static const Curve spring = Motion.spring;
  static const Curve springSoft = Motion.springSoft;
  static const Curve exit = Motion.exit;

  /// True when the user prefers reduced motion via the OS or app settings.
  static bool prefersReducedMotion(
    BuildContext context, {
    bool reduceMotion = false,
  }) =>
      reduceMotion || (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  /// Returns [Duration.zero] when reduced motion is active.
  static Duration duration(
    BuildContext context,
    Duration base, {
    bool reduceMotion = false,
  }) => prefersReducedMotion(context, reduceMotion: reduceMotion)
      ? Duration.zero
      : base;

  /// Staggered entrance delay capped so long lists remain responsive.
  static Duration stagger(
    BuildContext context,
    int index, {
    bool reduceMotion = false,
  }) => prefersReducedMotion(context, reduceMotion: reduceMotion)
      ? Duration.zero
      : Motion.stagger(index);

  /// Consistent fade + subtle vertical slide transition for state swaps.
  static Widget fadeSlideTransition(
    Widget child,
    Animation<double> animation, {
    Offset offset = const Offset(0, 0.04),
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: emphasized,
      reverseCurve: exit,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: offset,
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  /// Consistent fade + subtle scale transition for transient HUD pills & dialogs.
  static Widget hudTransition(
    Widget child,
    Animation<double> animation, {
    double beginScale = 0.92,
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: emphasized,
      reverseCurve: exit,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: beginScale, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

/// Reusable `flutter_animate` presets that automatically respect reduced motion.
extension AppAnimateX on Widget {
  /// Subtle fade-in for lightweight text and secondary chrome.
  Widget appFadeIn({
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = AppAnimator.standard,
  }) {
    return Builder(
      builder: (context) {
        if (AppAnimator.prefersReducedMotion(context)) return this;
        return animate(delay: delay).fadeIn(duration: duration, curve: curve);
      },
    );
  }

  /// Editorial fade + subtle directional slide for sections, rows, and forms.
  Widget appFadeSlide({
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 380),
    double beginY = 0.06,
    double beginX = 0,
    Curve curve = AppAnimator.emphasized,
  }) {
    return Builder(
      builder: (context) {
        if (AppAnimator.prefersReducedMotion(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: duration, curve: curve)
            .slide(
              begin: Offset(beginX, beginY),
              end: Offset.zero,
              duration: duration,
              curve: curve,
            );
      },
    );
  }

  /// Crisp fade + slight scale settle for buttons, cards, badges, and dialogs.
  Widget appScaleIn({
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 320),
    double begin = 0.94,
    Curve curve = AppAnimator.emphasized,
  }) {
    return Builder(
      builder: (context) {
        if (AppAnimator.prefersReducedMotion(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: duration, curve: curve)
            .scale(
              begin: Offset(begin, begin),
              end: const Offset(1, 1),
              duration: duration,
              curve: curve,
            );
      },
    );
  }

  /// Staggered entrance for list rows, grid items, and channel rail tiles.
  Widget appStagger(
    int index, {
    Duration duration = const Duration(milliseconds: 340),
    double beginY = 0.08,
    Curve curve = AppAnimator.emphasized,
  }) {
    return Builder(
      builder: (context) {
        if (AppAnimator.prefersReducedMotion(context)) return this;
        final delay = Duration(milliseconds: 28 + (index.clamp(0, 10) * 32));
        return animate(delay: delay)
            .fadeIn(duration: duration, curve: curve)
            .slideY(begin: beginY, end: 0, duration: duration, curve: curve);
      },
    );
  }

  /// Cinematic reveal for hero banners and brand stages: fade + lift + settle.
  Widget appHeroReveal({
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 520),
    Curve curve = AppAnimator.emphasized,
  }) {
    return Builder(
      builder: (context) {
        if (AppAnimator.prefersReducedMotion(context)) return this;
        return animate(delay: delay)
            .fadeIn(duration: duration, curve: curve)
            .slideY(begin: 0.04, end: 0, duration: duration, curve: curve)
            .scale(
              begin: const Offset(0.985, 0.985),
              end: const Offset(1, 1),
              duration: duration,
              curve: curve,
            );
      },
    );
  }
}
