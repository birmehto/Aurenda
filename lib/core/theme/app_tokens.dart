import 'package:material_ui/material_ui.dart';

/// Spacing, radius and motion tokens shared by every surface.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;

  /// Horizontal page padding, compact vs. wide layouts.
  static const double gutterCompact = 20;
  static const double gutterWide = 40;
}

abstract final class Radii {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 26;
  static const double xxl = 34;
  static const double pill = 999;
}

abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 130);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);
  static const Duration overlay = Duration(milliseconds: 240);
  static const Duration entrance = Duration(milliseconds: 520);

  /// Slow, ambient drift used by the backdrop.
  static const Duration ambient = Duration(seconds: 34);

  static const Curve curve = Curves.easeOutCubic;
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);
  static const Curve spring = Cubic(0.34, 1.32, 0.64, 1);
  static const Curve springSoft = Cubic(0.22, 1.16, 0.36, 1);
  static const Curve exit = Curves.easeInCubic;

  /// Stagger between successive rows in an entrance sequence.
  static Duration stagger(int index) =>
      Duration(milliseconds: 40 + (index.clamp(0, 8) * 35));
}

/// Soft elevation used instead of hairline borders on artwork surfaces.
abstract final class Elevation {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> sheet = [
    BoxShadow(color: Color(0x99000000), blurRadius: 34, offset: Offset(0, 14)),
  ];

  /// A soft azure aura that follows focus. Kept wide and low-alpha so it reads
  /// as crisp light on the surface rather than a loud neon outline.
  static const List<BoxShadow> focusGlow = [
    BoxShadow(
      color: Color(0x384F8EFF),
      blurRadius: 28,
      spreadRadius: 1,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> signalGlow = [
    BoxShadow(color: Color(0x2E3B82F6), blurRadius: 20, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x8C000000), blurRadius: 30, offset: Offset(0, 14)),
  ];
}
