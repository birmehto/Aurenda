import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';

import '../../../player/domain/playback_request.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/iptv_credentials.dart';
import '../demo_catalog.dart';
import 'iptv_source.dart';

/// In-app provider used for the demo library and as a zero-network fallback.
class DemoSource implements IptvSource {
  DemoSource() : credentials = IptvCredentials.demo();

  @override
  final IptvCredentials credentials;

  @override
  ProviderKind get kind => ProviderKind.demo;

  @override
  Future<ProviderSession> authenticate() async => DemoCatalog.session;

  @override
  Future<List<Category>> fetchCategories() async => DemoCatalog.categories;

  @override
  Future<List<Channel>> fetchChannels() async => DemoCatalog.channels;

  @override
  Future<PlaybackSource> playbackSource(Channel channel) async {
    final url = channel.directStreamUrl;
    if (url == null || url.isEmpty) {
      return const PlaybackSource(candidates: []);
    }
    return PlaybackSource(candidates: [url]);
  }
}
