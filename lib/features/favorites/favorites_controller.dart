import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/logging/app_logger.dart';

final favoritesProvider = NotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

/// Favourite channel ids, persisted locally.
class FavoritesController extends Notifier<Set<String>> {
  static const _logger = AppLogger('favorites');

  @override
  Set<String> build() {
    return ref.watch(appPreferencesProvider).readFavorites().toSet();
  }

  bool isFavorite(String channelId) => state.contains(channelId);

  void toggle(String channelId) {
    final next = {...state};
    final added = next.add(channelId);
    if (!added) next.remove(channelId);
    state = next;
    ref.read(appPreferencesProvider).writeFavorites(next);
    _logger.info(
      added ? 'Channel saved to favourites' : 'Channel removed from favourites',
      detail: 'channel $channelId · ${next.length} saved',
    );
  }

  void clear() {
    state = const {};
    ref.read(appPreferencesProvider).writeFavorites(const []);
    _logger.info('All favourites cleared');
  }
}

/// Whether the favourites grid is in "tap to remove" mode.
class FavoritesEditMode extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void exit() => state = false;
}

final favoritesEditModeProvider = NotifierProvider<FavoritesEditMode, bool>(
  FavoritesEditMode.new,
);
