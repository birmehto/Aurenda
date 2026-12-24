import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/utils/url_utils.dart';
import '../../../player/domain/playback_request.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/channel.dart';
import '../../domain/entities/iptv_credentials.dart';
import 'iptv_source.dart';

/// Xtream Codes / XUI.one compatible adapter.
///
/// Endpoints used:
///  GET {server}/player_api.php?username=&password=                       account + server info
///  GET {server}/player_api.php?action=get_live_categories                categories
///  GET {server}/player_api.php?action=get_live_streams                   channels
///  GET {server}/player_api.php?action=get_short_epg&stream_id=&limit=    current/upcoming EPG
/// Streams are mounted at {server}/live/{user}/{pass}/{id}.{ext}.
class XtreamSource implements IptvSource, RefreshableSource {
  XtreamSource({required this.credentials, Dio? dio})
    : _dio = dio ?? DioFactory.create(),
      _base = normalizeServerUrl(credentials.serverUrl);

  static const _logger = AppLogger('xtream');

  @override
  final IptvCredentials credentials;
  final Dio _dio;
  final String _base;

  static const List<String> _defaultFormats = ['m3u8', 'ts'];
  List<String> _allowedFormats = _defaultFormats;
  ProviderSession? _session;

  @override
  ProviderKind get kind => ProviderKind.xtream;

  @override
  void invalidateCache() {
    _session = null;
    _allowedFormats = _defaultFormats;
  }

  @override
  Future<ProviderSession> authenticate() async {
    _logger.debug('Authenticating Xtream account', credentials.displayHost);
    final data = await _requestJson(null);
    final session = _parseAuth(data);
    _session = session;
    final userInfo = data['user_info'];
    final formats = parseAllowedOutputFormats(
      userInfo is Map ? userInfo['allowed_output_formats'] : null,
    );
    if (formats.isNotEmpty) _allowedFormats = formats;
    _logger.debug('Xtream formats available', _allowedFormats.join(', '));
    return session;
  }

  @override
  Future<List<Category>> fetchCategories() async {
    final data = await _requestJson('get_live_categories');
    if (data is! List) return const [];
    final categories = data
        .whereType<Map>()
        .map((raw) => mapXtreamCategory(Map<String, dynamic>.from(raw)))
        .where((category) => category.name.isNotEmpty)
        .toList(growable: false);
    _logger.debug('Xtream categories fetched', '${categories.length} found');
    return categories;
  }

  @override
  Future<List<Channel>> fetchChannels() async {
    final data = await _requestJson('get_live_streams');
    if (data is! List) return const [];
    final channels = data
        .whereType<Map>()
        .map((raw) => mapXtreamChannel(Map<String, dynamic>.from(raw)))
        .where((channel) => channel.name.isNotEmpty)
        .toList(growable: false);
    _logger.debug('Xtream channels fetched', '${channels.length} found');
    return channels;
  }

  /// Fetches short EPG listings (now playing & upcoming) for one live stream.
  Future<List<XtreamEpgEntry>> fetchShortEpg(
    String streamId, {
    int limit = 4,
  }) async {
    if (streamId.trim().isEmpty) return const [];
    try {
      final data = await _requestJson(
        'get_short_epg',
        extraQuery: {'stream_id': streamId, 'limit': '$limit'},
      );
      if (data is! Map || data['epg_listings'] is! List) return const [];
      return (data['epg_listings'] as List)
          .whereType<Map>()
          .map((raw) => XtreamEpgEntry.fromJson(Map<String, dynamic>.from(raw)))
          .where((entry) => entry.title.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      _logger.debug('Short EPG unavailable', error);
      return const [];
    }
  }

  @override
  Future<PlaybackSource> playbackSource(Channel channel) async {
    final user = Uri.encodeComponent(credentials.username);
    final pass = Uri.encodeComponent(credentials.password);
    final base = _base;
    final formats = _allowedFormats;
    final candidates = <String>[];
    for (final ext in formats) {
      if (ext == 'm3u8' || ext == 'ts' || ext == 'm3u') {
        candidates.add('$base/live/$user/$pass/${channel.id}.$ext');
      }
    }
    if (candidates.isEmpty) {
      candidates.addAll([
        '$base/live/$user/$pass/${channel.id}.m3u8',
        '$base/live/$user/$pass/${channel.id}.ts',
      ]);
    }
    final source = PlaybackSource(candidates: candidates);
    SourceUtils.ensurePlayable(source);
    return source;
  }

  ProviderSession? get session => _session;

  Future<dynamic> _requestJson(
    String? action, {
    Map<String, String> extraQuery = const {},
  }) async {
    final query = <String, String>{
      'username': credentials.username,
      'password': credentials.password,
      'action': ?action,
      ...extraQuery,
    };
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _dio.get<String>(
          '$_base/player_api.php',
          queryParameters: query,
        );
        final body = response.data ?? '';
        final decoded = jsonDecode(body);
        if (decoded is Map && decoded['user_info'] is Map) {
          final userInfo = decoded['user_info'] as Map;
          final auth = userInfo['auth'];
          final authValue = auth is num ? auth.toInt() : int.tryParse('$auth');
          if (authValue == 0) {
            final message = userInfo['message']?.toString();
            _logger.warn(
              'Xtream authentication rejected',
              error: message?.isNotEmpty == true ? message : null,
            );
            throw ApiException(
              ApiErrorKind.auth,
              message?.isNotEmpty == true
                  ? message!
                  : 'The provider rejected those credentials.',
            );
          }
        }
        return decoded;
      } on ApiException {
        rethrow;
      } on DioException catch (error) {
        lastError = error;
        final transient =
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.connectionError ||
            (error.type == DioExceptionType.badResponse &&
                (error.response?.statusCode ?? 0) >= 500);
        if (attempt == 0 && transient) {
          _logger.debug('Retrying a transient Xtream request', error.type.name);
          continue;
        }
        _logger.warn(
          'Xtream request failed',
          error:
              '${error.type.name} · status ${error.response?.statusCode ?? 'none'}',
        );
        throw ApiException.fromDio(error);
      } on FormatException catch (error) {
        _logger.warn('Xtream returned an unreadable response', error: error);
        throw ApiException(
          ApiErrorKind.parse,
          'The provider returned an unreadable response.',
          cause: error,
        );
      }
    }
    _logger.warn('Xtream provider could not be reached', error: lastError);
    throw ApiException(
      ApiErrorKind.network,
      'The provider could not be reached.',
      cause: lastError,
    );
  }
}

/// Normalises `allowed_output_formats` from Xtream panels, which send either
/// a list of strings or a comma-separated string. Unknown shapes fall back to
/// the default candidate formats instead of throwing.
List<String> parseAllowedOutputFormats(Object? raw) {
  final Iterable<Object?> values;
  if (raw is List) {
    values = raw;
  } else if (raw is String) {
    values = raw.split(',');
  } else {
    return const [];
  }
  final formats = <String>{};
  for (final value in values) {
    final format = value?.toString().trim().toLowerCase() ?? '';
    if (format.isNotEmpty) formats.add(format);
  }
  return formats.toList(growable: false);
}

Category mapXtreamCategory(Map<String, dynamic> raw) {
  return Category(
    id: (raw['category_id'] ?? '').toString(),
    name: (raw['category_name'] ?? '').toString().trim(),
    sortOrder: int.tryParse('${raw['parent_id'] ?? ''}') ?? 0,
  );
}

Channel mapXtreamChannel(Map<String, dynamic> raw) {
  final icon = (raw['stream_icon'] ?? '').toString().trim();
  final archive = raw['tv_archive'];
  return Channel(
    id: (raw['stream_id'] ?? '').toString(),
    name: (raw['name'] ?? '').toString().trim(),
    categoryId: (raw['category_id'] ?? '').toString(),
    number: int.tryParse('${raw['num'] ?? ''}'),
    logoUrl: icon.isEmpty ? null : icon,
    epgChannelId: (raw['epg_channel_id'] ?? '')?.toString(),
    hasArchive: archive == 1 || archive == '1' || archive == true,
  );
}

/// Decoded Xtream `get_short_epg` entry. Panels frequently base64-encode
/// `title` and `description`.
class XtreamEpgEntry {
  const XtreamEpgEntry({
    required this.title,
    this.description = '',
    this.start,
    this.end,
  });

  final String title;
  final String description;
  final DateTime? start;
  final DateTime? end;

  factory XtreamEpgEntry.fromJson(Map<String, dynamic> json) {
    final startTs = int.tryParse('${json['start_timestamp'] ?? ''}');
    final endTs = int.tryParse('${json['stop_timestamp'] ?? ''}');
    return XtreamEpgEntry(
      title: _maybeDecodeBase64('${json['title'] ?? ''}').trim(),
      description: _maybeDecodeBase64('${json['description'] ?? ''}').trim(),
      start: startTs != null && startTs > 0
          ? DateTime.fromMillisecondsSinceEpoch(startTs * 1000)
          : null,
      end: endTs != null && endTs > 0
          ? DateTime.fromMillisecondsSinceEpoch(endTs * 1000)
          : null,
    );
  }

  static String _maybeDecodeBase64(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    try {
      return utf8.decode(base64Decode(trimmed));
    } catch (_) {
      return trimmed;
    }
  }
}

ProviderSession _parseAuth(dynamic data) {
  if (data is! Map) {
    throw ApiException(
      ApiErrorKind.parse,
      'The provider did not return account information.',
    );
  }
  final user = data['user_info'];
  if (user is! Map) {
    throw ApiException(
      ApiErrorKind.parse,
      'The provider did not return account information.',
    );
  }
  final auth = user['auth'];
  final authValue = auth is num ? auth.toInt() : int.tryParse('$auth');
  if (authValue != 1) {
    final message = user['message']?.toString();
    throw ApiException(
      ApiErrorKind.auth,
      message?.isNotEmpty == true
          ? message!
          : 'The provider rejected those credentials.',
    );
  }

  final server = data['server_info'] is Map
      ? data['server_info'] as Map
      : const {};
  final host = (server['url'] ?? '').toString();
  final expiresRaw = user['exp_date']?.toString();
  final expiresSeconds = int.tryParse(expiresRaw ?? '');

  return ProviderSession(
    providerName: host.isNotEmpty ? host : 'Xtream provider',
    kind: ProviderKind.xtream,
    isDemo: false,
    username: user['username']?.toString(),
    status: user['status']?.toString(),
    expiresAt: (expiresSeconds == null || expiresSeconds <= 0)
        ? null
        : DateTime.fromMillisecondsSinceEpoch(expiresSeconds * 1000),
    maxConnections: int.tryParse('${user['max_connections'] ?? ''}'),
    activeConnections: int.tryParse('${user['active_cons'] ?? ''}'),
    timezone: server['timezone']?.toString(),
  );
}
