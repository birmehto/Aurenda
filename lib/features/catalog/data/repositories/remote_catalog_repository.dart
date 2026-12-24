import '../../../../core/logging/app_logger.dart';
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

  static const _logger = AppLogger('catalog');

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
    _logger.debug('Authenticating provider', credentials.kind.name);
    final session = await source.authenticate();
    _logger.info(
      'Provider authenticated',
      detail: '${session.kind.name} · ${session.providerName}',
    );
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
      _logger.info(
        'Using cached channel library',
        detail:
            '${cached.catalog.channels.length} channels · saved ${cached.savedAt.toLocal()}',
      );
      return cached.catalog;
    }

    final source = this.source;
    if (forceRefresh && source is RefreshableSource) {
      (source as RefreshableSource).invalidateCache();
    }

    try {
      _logger.debug(
        'Fetching channel library',
        forceRefresh ? 'forced refresh' : 'cache missing or stale',
      );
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
      _logger.info(
        'Channel library loaded',
        detail:
            '${catalog.channels.length} channels · ${catalog.categories.length} categories',
      );
      return catalog;
    } on ApiException catch (error) {
      final offline =
          error.kind == ApiErrorKind.network ||
          error.kind == ApiErrorKind.timeout;
      if (cached != null && offline) {
        _logger.warn(
          'Provider unreachable; serving the cached library',
          error: error.message,
        );
        return cached.catalog;
      }
      _logger.warn('Channel library load failed', error: error.message);
      rethrow;
    }
  }

  @override
  Future<PlaybackSource> playbackSource(Channel channel) =>
      source.playbackSource(channel);
}
