import 'package:dio/dio.dart';

import '../logging/app_logger.dart';

/// Shared HTTP client factory. Kept deliberately small: timeouts, redirects,
/// and a header that identifies the app to providers.
class DioFactory {
  static Dio create({String baseUrl = ''}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        followRedirects: true,
        maxRedirects: 5,
        headers: const {'User-Agent': 'Aurenda/1.0 (Flutter; Android)'},
        responseType: ResponseType.plain,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final logger = const AppLogger('http');
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          logger.debug(
            '${options.method} ${options.uri.host}${options.uri.path}',
          );
          handler.next(options);
        },
        onError: (error, handler) {
          logger.debug(
            'failed ${error.requestOptions.uri.host} ${error.type.name}',
          );
          handler.next(error);
        },
      ),
    );
    return dio;
  }
}
