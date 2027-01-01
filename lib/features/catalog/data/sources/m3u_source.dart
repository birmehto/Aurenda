import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show compute;

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../player/domain/playback_request.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../../domain/entities/iptv_credentials.dart';
import 'iptv_source.dart';
import 'm3u_parser.dart';

/// Adapter for plain M3U/M3U8 playlists, including Xtream `get.php` exports.
class M3uSource implements IptvSource, RefreshableSource {
  M3uSource({required this.credentials, Dio? dio})
    : _dio = dio ?? DioFactory.create();

  @override
  final IptvCredentials credentials;
  final Dio _dio;
  ParsedPlaylist? _playlist;
  Future<ParsedPlaylist>? _inFlight;
  int _cacheEpoch = 0;

  @override
  void invalidateCache() {
    _cacheEpoch++;
    _playlist = null;
    _inFlight = null;
  }

  @override
  ProviderKind get kind => ProviderKind.m3u;

  @override
  Future<ProviderSession> authenticate() async {
    final playlist = await _load();
    if (playlist.channels.isEmpty) {
      throw ApiException(
        ApiErrorKind.parse,
        'The playlist contained no live channels. Check the URL and try again.',
      );
    }
    final uri = Uri.tryParse(credentials.m3uUrl);
    return ProviderSession(
      providerName: uri?.host.isNotEmpty == true ? uri!.host : 'M3U playlist',
      kind: ProviderKind.m3u,
      isDemo: false,
      status: 'Active',
    );
  }

  @override
  Future<List<Category>> fetchCategories() async => (await _load()).categories;

  @override
  Future<List<Channel>> fetchChannels() async => (await _load()).channels;

  @override
  Future<PlaybackSource> playbackSource(Channel channel) async {
    final source = m3uPlaybackSource(channel);
    SourceUtils.ensurePlayable(source);
    return source;
  }

  Future<ParsedPlaylist> _load() {
    final cached = _playlist;
    if (cached != null) {
      return Future.value(cached);
    }
    final active = _inFlight;
    if (active != null) return active;
    late final Future<ParsedPlaylist> tracked;
    tracked = _fetchPlaylist().whenComplete(() {
      if (identical(_inFlight, tracked)) _inFlight = null;
    });
    _inFlight = tracked;
    return tracked;
  }

  Future<ParsedPlaylist> _fetchPlaylist() async {
    final epoch = _cacheEpoch;
    try {
      final response = await _dio.get<String>(
        credentials.m3uUrl,
        options: Options(responseType: ResponseType.plain),
      );
      final body = response.data ?? '';
      if (body.trim().isEmpty) {
        throw ApiException(
          ApiErrorKind.parse,
          'The playlist URL returned an empty response.',
        );
      }
      if (!body.contains('#EXTM3U') && !body.contains('#EXTINF')) {
        throw ApiException(
          ApiErrorKind.parse,
          'That URL does not look like an M3U playlist.',
        );
      }
      final parsed = body.length > 32 * 1024
          ? await compute(parseM3uPlaylist, body)
          : parseM3uPlaylist(body);
      if (epoch == _cacheEpoch) _playlist = parsed;
      return parsed;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        throw ApiException(
          ApiErrorKind.auth,
          'The playlist link was rejected as unauthorised or expired.',
          statusCode: error.response?.statusCode,
          cause: error,
        );
      }
      throw ApiException.fromDio(error);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(
        ApiErrorKind.parse,
        'The playlist could not be parsed.',
        cause: error,
      );
    }
  }
}
