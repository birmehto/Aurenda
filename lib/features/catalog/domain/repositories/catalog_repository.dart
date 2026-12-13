import '../entities/catalog.dart';
import '../entities/channel.dart';
import '../entities/iptv_credentials.dart';
import '../../../../features/player/domain/playback_request.dart';

/// Contract every IPTV provider adapter implements. Adding a new provider
/// means adding an implementation, not touching the UI or state layers.
abstract interface class CatalogRepository {
  IptvCredentials get credentials;

  /// Validates credentials and returns account/server metadata.
  Future<ProviderSession> authenticate();

  /// Loads the live catalogue, optionally bypassing the on-disk cache.
  Future<Catalog> load({bool forceRefresh = false});

  /// Resolves playable URLs and headers for a channel.
  Future<PlaybackSource> playbackSource(Channel channel);
}
