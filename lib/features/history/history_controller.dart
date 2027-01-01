import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

final historyProvider = NotifierProvider<HistoryController, List<String>>(
  HistoryController.new,
);

/// Most-recently-watched channel ids, newest first.
class HistoryController extends Notifier<List<String>> {
  static const int maxEntries = 24;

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
  }

  void clear() {
    state = const [];
    ref.read(appPreferencesProvider).writeHistory(const []);
  }
}
