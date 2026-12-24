import '../../../../core/network/api_exception.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../../domain/entities/iptv_credentials.dart';
import '../../../player/domain/playback_request.dart';

/// Low-level adapter contract. Each provider speaks its own protocol;
/// everything above this boundary consumes provider-neutral entities.
abstract interface class IptvSource {
  IptvCredentials get credentials;
  ProviderKind get kind;

  Future<ProviderSession> authenticate();
  Future<List<Category>> fetchCategories();
  Future<List<Channel>> fetchChannels();
  Future<PlaybackSource> playbackSource(Channel channel);
}

/// Optional capability for adapters that cache fetched/parsed provider data
/// in memory and need to drop it when the viewer requests a forced refresh.
abstract interface class RefreshableSource {
  void invalidateCache();
}

/// Shared helpers for adapters.
abstract final class SourceUtils {
  static void ensurePlayable(PlaybackSource source) {
    if (source.isEmpty) {
      throw ApiException(
        ApiErrorKind.parse,
        'No playable stream was provided for this channel.',
      );
    }
  }
}
