import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/url_utils.dart';
import '../../../player/domain/playback_request.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/channel.dart';
import '../../domain/entities/iptv_credentials.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../catalog_builder.dart';
import '../catalog_cache.dart';
import '../sources/iptv_source.dart';

/// Repository shared by every network-backed provider. It owns caching,
/// catalogue normalisation and stale-while-offline behaviour; adapters only
/// translate provider payloads.
class RemoteCatalogRepository implements CatalogRepository {
  RemoteCatalogRepository({required this.source, this.cache});

  final IptvSource source;
  final CatalogCache? cache;

  static const Duration maxCacheAge = Duration(hours: 6);

  Future<Catalog>? _inFlight;

  @override
  IptvCredentials get credentials => source.credentials;

  String get _cacheKey => stableHash(
    '${credentials.kind.name}|${credentials.serverUrl}|${credentials.username}|${credentials.m3uUrl}',
  );

  @override
  Future<ProviderSession> authenticate() async {
    final session = await source.authenticate();
    return session;
  }

  @override
  Future<Catalog> load({bool forceRefresh = false}) {
    final active = _inFlight;
    if (active != null) return active;
    final future = _load(forceRefresh);
    _inFlight = future;
    return future.whenComplete(() => _inFlight = null);
  }

  Future<Catalog> _load(bool forceRefresh) async {
    final cached = await cache?.read(_cacheKey);
    final isFresh =
        cached != null &&
        DateTime.now().difference(cached.savedAt) < maxCacheAge;
    if (!forceRefresh && isFresh) {
      return cached.catalog;
    }

    final source = this.source;
    if (forceRefresh && source is RefreshableSource) {
      (source as RefreshableSource).invalidateCache();
    }

    try {
      final session = await source.authenticate();
      final (categories, channels) = await (
        source.fetchCategories(),
        source.fetchChannels(),
      ).wait;
      final catalog = buildCatalog(
        session: session,
        categories: categories,
        channels: channels,
      );
      if (catalog.channels.isEmpty) {
        throw ApiException(
          ApiErrorKind.parse,
          'This provider returned no live channels.',
        );
      }
      await cache?.write(_cacheKey, catalog);
      return catalog;
    } on ApiException catch (error) {
      final offline =
          error.kind == ApiErrorKind.network ||
          error.kind == ApiErrorKind.timeout;
      if (cached != null && offline) {
        return cached.catalog;
      }
      rethrow;
    }
  }

  @override
  Future<PlaybackSource> playbackSource(Channel channel) =>
      source.playbackSource(channel);
}
