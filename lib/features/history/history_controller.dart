import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/logging/app_logger.dart';

final historyProvider = NotifierProvider<HistoryController, List<String>>(
  HistoryController.new,
);

/// Most-recently-watched channel ids, newest first.
class HistoryController extends Notifier<List<String>> {
  static const int maxEntries = 24;
  static const _logger = AppLogger('history');

  @override
  List<String> build() {
    return ref.watch(appPreferencesProvider).readHistory();
  }

  void record(String channelId) {
    if (state.isNotEmpty && state.first == channelId) return;
    final next = [
      channelId,
      ...state.where((id) => id != channelId),
    ].take(maxEntries).toList();
    state = next;
    ref.read(appPreferencesProvider).writeHistory(next);
    _logger.debug('Watch history recorded', 'channel $channelId');
  }

  void clear() {
    state = const [];
    ref.read(appPreferencesProvider).writeHistory(const []);
    _logger.info('Watch history cleared');
  }
}
