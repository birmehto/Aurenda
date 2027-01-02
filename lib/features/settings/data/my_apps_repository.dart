import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/developer_app.dart';

/// Fetches and caches Bir Mehto's published apps from `my-apps-api`
/// (GitHub Pages primary, raw GitHub fallback) with a 24-hour local cache.
class MyAppsRepository {
  MyAppsRepository({
    required this.preferences,
    Dio? dio,
    DateTime Function()? clock,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 6),
               receiveTimeout: const Duration(seconds: 6),
             ),
           ),
       _now = clock ?? DateTime.now;

  static const String currentPackage = 'com.bir.airlit';
  static const String primaryUrl =
      'https://birmehto.github.io/my-apps-api/apps.json';
  static const String fallbackUrl =
      'https://raw.githubusercontent.com/birmehto/my-apps-api/main/apps.json';
  static const String _cacheJsonKey = 'my_apps_api_cache_json_v1';
  static const String _cacheTimeKey = 'my_apps_api_cache_ts_v1';
  static const Duration cacheTtl = Duration(hours: 24);

  final SharedPreferences preferences;
  final Dio _dio;
  final DateTime Function() _now;

  Future<MyAppsCatalog?> load({bool forceRefresh = false}) async {
    final cachedRaw = preferences.getString(_cacheJsonKey);
    final cachedAtMs = preferences.getInt(_cacheTimeKey);
    final cachedCatalog = _decodeCatalog(cachedRaw);

    final isFresh =
        !forceRefresh &&
        cachedCatalog != null &&
        cachedAtMs != null &&
        _now().difference(DateTime.fromMillisecondsSinceEpoch(cachedAtMs)) <
            cacheTtl;
    if (isFresh) return cachedCatalog;

    final fetchedRaw = await _fetchRawJson();
    if (fetchedRaw != null) {
      final parsed = _decodeCatalog(fetchedRaw);
      if (parsed != null) {
        await preferences.setString(_cacheJsonKey, fetchedRaw);
        await preferences.setInt(_cacheTimeKey, _now().millisecondsSinceEpoch);
        return parsed;
      }
    }

    // Fall back to stale cache when offline.
    return cachedCatalog;
  }

  Future<String?> _fetchRawJson() async {
    for (final url in const [primaryUrl, fallbackUrl]) {
      try {
        final response = await _dio.get<String>(
          url,
          options: Options(responseType: ResponseType.plain),
        );
        final body = response.data;
        if (response.statusCode == 200 && body != null && body.trim().isNotEmpty) {
          return body;
        }
      } catch (_) {
        // Try fallback URL next.
      }
    }
    return null;
  }

  MyAppsCatalog? _decodeCatalog(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return MyAppsCatalog.parse(decoded, excludePackage: currentPackage);
    } catch (_) {
      return null;
    }
  }
}
