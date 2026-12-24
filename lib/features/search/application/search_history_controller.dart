import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/logging/app_logger.dart';

final searchHistoryProvider =
    NotifierProvider<SearchHistoryController, List<String>>(
      SearchHistoryController.new,
    );

/// Recent search terms, newest first, persisted locally.
class SearchHistoryController extends Notifier<List<String>> {
  static const int maxEntries = 8;
  static const _logger = AppLogger('search');

  @override
  List<String> build() => ref.watch(appPreferencesProvider).readSearches();

  void remember(String query) {
    final term = query.trim();
    if (term.length < 2) return;
    final next = [
      term,
      ...state.where((entry) => entry.toLowerCase() != term.toLowerCase()),
    ].take(maxEntries).toList(growable: false);
    state = next;
    ref.read(appPreferencesProvider).writeSearches(next);
    _logger.debug('Recent search saved', '${next.length} stored');
  }

  void clear() {
    state = const [];
    ref.read(appPreferencesProvider).writeSearches(const []);
    _logger.info('Recent searches cleared');
  }
}
