import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

/// Favourite channel ids, persisted locally.
class FavoritesController extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return ref.read(appPreferencesProvider).readFavorites().toSet();
  }

  bool isFavorite(String channelId) => state.contains(channelId);

  void toggle(String channelId) {
    final next = {...state};
    if (!next.remove(channelId)) {
      next.add(channelId);
    }
    state = next;
    ref.read(appPreferencesProvider).writeFavorites(next);
  }

  void clear() {
    state = const {};
    ref.read(appPreferencesProvider).writeFavorites(const []);
  }
}
