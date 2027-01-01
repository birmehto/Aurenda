import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/catalog/domain/entities/channel.dart';
import '../../features/history/history_controller.dart';
import '../../features/player/domain/playback_request.dart';

/// Opens the player immediately with a queue so channel zapping keeps the
/// order the viewer was browsing. Channel tuning is never interrupted by ads.
void openChannel(
  BuildContext context,
  WidgetRef ref,
  Channel channel,
  List<Channel> queue, {
  String label = '',
}) {
  final resolvedQueue = queue.isEmpty ? <Channel>[channel] : queue;
  var index = resolvedQueue.indexWhere((item) => item.id == channel.id);
  if (index < 0) {
    index = 0;
  }
  ref.read(historyProvider.notifier).record(channel.id);
  if (!context.mounted) return;
  context.push(
    '/player',
    extra: PlaybackRequest(queue: resolvedQueue, index: index, label: label),
  );
}

void openPlayerRequest(BuildContext context, PlaybackRequest request) {
  context.push('/player', extra: request);
}
