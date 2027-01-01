import 'package:material_ui/material_ui.dart';

/// 4pt spacing grid shared across every screen.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  static const double gutterCompact = 16;
  static const double gutterWide = 32;
}

/// Disciplined, concentric radius hierarchy. Tools, controls, and broadcast
/// rows stay crisp and restrained rather than pill-shaped by default.
abstract final class Radii {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double pill = 999;
}

/// Fast, functional motion tokens. Transitions confirm state changes without
/// delaying frequent tuning actions or animating repeat visits.
abstract final class Motion {
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 160);
  static const Duration slow = Duration(milliseconds: 220);
  static const Duration overlay = Duration(milliseconds: 180);

  static const Curve curve = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
}

/// Elevation is carried by tonal surfaces and hairline dividers. Drop shadows
/// are reserved solely for floating dialogs, menus, and sheets.
abstract final class Elevation {
  static const List<BoxShadow> overlay = [
    BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 8)),
  ];
}
