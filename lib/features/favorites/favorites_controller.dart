import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

final favoritesProvider = NotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

/// Favourite channel ids, persisted locally.
class FavoritesController extends Notifier<Set<String>> {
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
  }

  void clear() {
    state = const {};
    ref.read(appPreferencesProvider).writeFavorites(const []);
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
