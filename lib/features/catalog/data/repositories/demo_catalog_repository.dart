import 'package:airlit/features/catalog/data/demo_catalog.dart';

import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import '../../domain/entities/iptv_credentials.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../../player/domain/playback_request.dart';

/// Repository for the bundled demo library.
class DemoCatalogRepository implements CatalogRepository {
  @override
  IptvCredentials get credentials => IptvCredentials.demo();

  @override
  Future<ProviderSession> authenticate() async => DemoCatalog.session;

  @override
  Future<Catalog> load({bool forceRefresh = false}) async {
    final catalog = buildDemoCatalog();
    return catalog;
  }

  @override
  Future<PlaybackSource> playbackSource(Channel channel) async {
    final url = channel.directStreamUrl;
    if (url == null || url.isEmpty) return const PlaybackSource(candidates: []);
    return PlaybackSource(candidates: [url]);
  }
}

Catalog buildDemoCatalog() {
  final categories = DemoCatalog.categories;
  final channels = DemoCatalog.channels;
  final byCategory = <String, List<Channel>>{};
  for (final channel in channels) {
    byCategory.putIfAbsent(channel.categoryId, () => []).add(channel);
  }
  return Catalog(
    categories: categories,
    channels: channels,
    byCategory: byCategory.map(
      (key, value) => MapEntry(key, List.unmodifiable(value)),
    ),
    session: DemoCatalog.session,
  );
}
