import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

/// Recent search terms, newest first, persisted locally.
class SearchHistoryController extends Notifier<List<String>> {
  static const int maxEntries = 8;

  @override
  List<String> build() => ref.read(appPreferencesProvider).readSearches();

  void remember(String query) {
    final term = query.trim();
    if (term.length < 2) return;
    final next = [
      term,
      ...state.where((entry) => entry.toLowerCase() != term.toLowerCase()),
    ].take(maxEntries).toList(growable: false);
    state = next;
    ref.read(appPreferencesProvider).writeSearches(next);
  }

  void clear() {
    state = const [];
    ref.read(appPreferencesProvider).writeSearches(const []);
  }
}
