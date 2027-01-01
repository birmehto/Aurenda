import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;

/// Shared HTTP client factory. Kept deliberately small: timeouts, redirects,
/// and a header that identifies the app to providers.
class DioFactory {
  static Dio create({String baseUrl = ''}) {
    final headers = <String, dynamic>{
      if (!kIsWeb)
        'User-Agent': 'Airlit/1.0 (Flutter; ${defaultTargetPlatform.name})',
    };
    return Dio(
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
  }
}
