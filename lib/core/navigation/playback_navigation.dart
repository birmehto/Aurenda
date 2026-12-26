import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/history/history_controller.dart';
import '../../features/ads/application/ad_providers.dart';
import '../../features/catalog/domain/entities/channel.dart';
import '../../features/player/domain/playback_request.dart';

/// Opens the player with a queue so channel zapping keeps the order the
/// viewer was browsing.
Future<void> openChannel(
  BuildContext context,
  WidgetRef ref,
  Channel channel,
  List<Channel> queue, {
  String label = '',
}) async {
  final resolvedQueue = queue.isEmpty ? <Channel>[channel] : queue;
  var index = resolvedQueue.indexWhere((item) => item.id == channel.id);
  if (index < 0) {
    index = 0;
  }
  final history = ref.read(historyProvider.notifier);
  if (ref.read(adsSupportedProvider)) {
    try {
      await ref.read(adServiceProvider).maybeShowInterstitial();
    } catch (_) {
      // An ad failure must never block tuning in.
    }
  }
  if (!context.mounted) return;
  history.record(channel.id);
  context.push(
    '/player',
    extra: PlaybackRequest(queue: resolvedQueue, index: index, label: label),
  );
}

void openPlayerRequest(BuildContext context, PlaybackRequest request) {
  context.push('/player', extra: request);
}
