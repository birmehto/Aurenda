import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;

import '../logging/app_logger.dart';

/// Shared HTTP client factory. Kept deliberately small: timeouts, redirects,
/// and a header that identifies the app to providers.
class DioFactory {
  static Dio create({String baseUrl = ''}) {
    final headers = <String, dynamic>{
      if (!kIsWeb)
        'User-Agent': 'Aurenda/1.0 (Flutter; ${defaultTargetPlatform.name})',
    };
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        followRedirects: true,
        maxRedirects: 5,
        headers: headers,
        responseType: ResponseType.plain,
        validateStatus: (status) =>
            status != null && status >= 200 && status < 300,
      ),
    );
    final logger = const AppLogger('http');
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.extra['aura.startedAt'] =
              DateTime.now().microsecondsSinceEpoch;
          logger.debug(
            '${options.method} ${options.uri.host}${options.uri.path}',
          );
          handler.next(options);
        },
        onResponse: (response, handler) {
          final startedAt =
              response.requestOptions.extra['aura.startedAt'] as int?;
          final elapsed = startedAt == null
              ? ''
              : ' ${(DateTime.now().microsecondsSinceEpoch - startedAt) ~/ 1000}ms';
          logger.debug(
            '${response.statusCode} ${response.requestOptions.uri.host}${response.requestOptions.uri.path}$elapsed',
          );
          handler.next(response);
        },
        onError: (error, handler) {
          logger.warn(
            'HTTP request failed',
            error:
                '${error.requestOptions.method} ${error.requestOptions.uri.host}${error.requestOptions.uri.path} · ${error.type.name}',
          );
          handler.next(error);
        },
      ),
    );
    return dio;
  }
}
