import 'package:meta/meta.dart';

import '../../catalog/domain/entities/channel.dart';

/// One or more candidate playable URLs for a channel, in preference order.
@immutable
class PlaybackSource {
  const PlaybackSource({required this.candidates, this.headers = const {}});

  final List<String> candidates;
  final Map<String, String> headers;

  bool get isEmpty => candidates.isEmpty;
}

/// A queue of channels handed to the player so that zapping, previous/next
/// and the in-player guide stay consistent with what the viewer was browsing.
@immutable
class PlaybackRequest {
  const PlaybackRequest({
    required this.queue,
    required this.index,
    this.label = '',
  });

  final List<Channel> queue;
  final int index;
  final String label;

  Channel get channel => queue[index];
  bool get hasQueue => queue.length > 1;
}
