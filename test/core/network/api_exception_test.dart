import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aurenda/core/network/api_exception.dart';

DioException _dio(DioExceptionType type, {int? status, String path = '/x'}) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response<dynamic>(requestOptions: options, statusCode: status),
  );
}

void main() {
  group('ApiException.fromDio', () {
    test('maps the three timeout variants to timeout', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        final mapped = ApiException.fromDio(_dio(type));
        expect(mapped.kind, ApiErrorKind.timeout, reason: type.name);
        expect(mapped.message, contains('too long'));
      }
    });

    test('maps connection errors and bad certificates to network', () {
      expect(
        ApiException.fromDio(_dio(DioExceptionType.connectionError)).kind,
        ApiErrorKind.network,
      );
      expect(
        ApiException.fromDio(_dio(DioExceptionType.badCertificate)).kind,
        ApiErrorKind.network,
      );
    });

    test('401 and 403 become auth failures with the status kept', () {
      for (final status in [401, 403]) {
        final mapped = ApiException.fromDio(
          _dio(DioExceptionType.badResponse, status: status),
        );
        expect(mapped.kind, ApiErrorKind.auth);
        expect(mapped.statusCode, status);
        expect(mapped.isAuth, isTrue);
      }
    });

    test('other bad responses stay http errors and name the status', () {
      final mapped = ApiException.fromDio(
        _dio(DioExceptionType.badResponse, status: 418),
      );
      expect(mapped.kind, ApiErrorKind.http);
      expect(mapped.statusCode, 418);
      expect(mapped.message, contains('418'));
    });

    test('a response without a status still reports http', () {
      final mapped = ApiException.fromDio(_dio(DioExceptionType.badResponse));
      expect(mapped.kind, ApiErrorKind.http);
      expect(mapped.message, contains('unknown'));
    });

    test('cancel becomes cancelled and unknown stays network', () {
      expect(
        ApiException.fromDio(_dio(DioExceptionType.cancel)).kind,
        ApiErrorKind.cancelled,
      );
      expect(
        ApiException.fromDio(_dio(DioExceptionType.unknown)).kind,
        ApiErrorKind.network,
      );
    });
  });

  group('friendlyMessage', () {
    test('rewrites transport failures into advice the viewer can act on', () {
      expect(
        ApiException(ApiErrorKind.timeout, 'raw').friendlyMessage,
        contains('not responding'),
      );
      expect(
        ApiException(ApiErrorKind.network, 'raw').friendlyMessage,
        contains('offline'),
      );
      expect(
        ApiException(ApiErrorKind.auth, 'raw').friendlyMessage,
        contains('Settings'),
      );
      expect(
        ApiException(ApiErrorKind.parse, 'raw').friendlyMessage,
        contains('could not read'),
      );
    });

    test('passes through messages that are already specific', () {
      final http = ApiException(ApiErrorKind.http, 'Server said 500');
      expect(http.friendlyMessage, 'Server said 500');
    });
  });

  test('isAuth is false for non-auth kinds', () {
    expect(ApiException(ApiErrorKind.parse, 'x').isAuth, isFalse);
    expect(ApiException(ApiErrorKind.http, 'x').isAuth, isFalse);
  });

  test('toString names the kind for logs', () {
    final error = ApiException(ApiErrorKind.http, 'boom', statusCode: 500);
    expect(error.toString(), contains('http'));
    expect(error.toString(), contains('500'));
  });
}
