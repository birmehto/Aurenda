import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Every route path in the app. Screens never hard-code these strings, so a
/// rename happens in one place.
abstract final class AppRoutes {
  static const home = '/home';
  static const live = '/live';
  static const search = '/search';
  static const favorites = '/favorites';
  static const settings = '/settings';
  static const connect = '/connect';
  static const player = '/player';

  /// The five shell branches in navigation order.
  static const tabs = [home, live, search, favorites, settings];
}

/// Typed navigation helpers, so intent reads at the call site.
extension AppNavigator on BuildContext {
  void goHome() => go(AppRoutes.home);
  void goLive() => go(AppRoutes.live);
  void goSearch() => go(AppRoutes.search);
  void goFavorites() => go(AppRoutes.favorites);
  void goSettings() => go(AppRoutes.settings);

  /// Connect lives outside the shell, so it is pushed rather than switched to.
  void openConnect() => push(AppRoutes.connect);
}
