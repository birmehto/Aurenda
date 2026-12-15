import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'device_profile.dart';

/// Breakpoint-driven measurements shared by every screen.
class AppLayout {
  const AppLayout(this.size, {this.isTelevision = false});

  factory AppLayout.of(BuildContext context) => AppLayout(
    MediaQuery.sizeOf(context),
    isTelevision: DeviceProfileScope.of(context).isTelevision,
  );

  final Size size;
  final bool isTelevision;

  bool get isCompact => size.width < 720;

  /// Wide enough for a permanent navigation rail.
  bool get isWide => size.width >= 960;

  /// Ten-foot / couch layout: large landscape surfaces (TVs, tablets, desktop).
  bool get isTelevisionFriendly =>
      isTelevision ||
      (size.shortestSide >= 600 &&
          size.width >= 960 &&
          size.width > size.height);

  double get gutter => isCompact ? 16 : (size.width >= 1400 ? 48 : 32);

  /// Televisions have no system bars, so 10-foot layouts keep their own
  /// overscan so the header and the last rail never touch the panel edge.
  double get topOverscan => isTelevision ? 44 : 0;
  double get bottomOverscan => isTelevision ? 40 : 0;

  double get maxContentWidth => 1720;

  double get heroHeight {
    if (isCompact) return 164;
    // Keep the feature card from swallowing short landscape windows.
    if (isTelevisionFriendly) {
      return math.min(380, math.max(300, size.height * 0.48));
    }
    return math.min(330, math.max(240, size.height * 0.45));
  }

  int gridColumnsFor(double availableWidth, double minTileWidth) {
    final columns = ((availableWidth + 12) / (minTileWidth + 12)).floor();
    return columns.clamp(1, 8);
  }

  double scaled(double value) {
    if (isTelevisionFriendly) return value * 1.12;
    if (isCompact) return value;
    return value * 1.04;
  }
}
