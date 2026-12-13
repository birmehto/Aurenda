import 'package:dio/dio.dart';

enum ApiErrorKind { network, timeout, auth, http, parse, cancelled, unknown }

/// A transport- or provider-level failure with a message that is safe to show.
class ApiException implements Exception {
  ApiException(this.kind, this.message, {this.statusCode, this.cause});

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;

  bool get isAuth => kind == ApiErrorKind.auth;

  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          ApiErrorKind.timeout,
          'The server took too long to respond. Check your connection and try again.',
          cause: error,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          ApiErrorKind.network,
          'Could not reach the provider. Check the address and your network.',
          cause: error,
        );
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 401 || status == 403) {
          return ApiException(
            ApiErrorKind.auth,
            'The provider rejected those credentials.',
            statusCode: status,
            cause: error,
          );
        }
        return ApiException(
          ApiErrorKind.http,
          'The provider returned an unexpected response (${status ?? 'unknown'}).',
          statusCode: status,
          cause: error,
        );
      case DioExceptionType.cancel:
        return ApiException(
          ApiErrorKind.cancelled,
          'Request cancelled.',
          cause: error,
        );
      case DioExceptionType.badCertificate:
        return ApiException(
          ApiErrorKind.network,
          'The provider’s security certificate could not be verified.',
          cause: error,
        );
      case DioExceptionType.unknown:
      default:
        return ApiException(
          ApiErrorKind.network,
          'Network request failed. Check your connection and try again.',
          cause: error,
        );
    }
  }

  String get friendlyMessage {
    switch (kind) {
      case ApiErrorKind.timeout:
        return 'The provider is not responding. Pull to refresh or try again.';
      case ApiErrorKind.network:
        return 'You appear to be offline, or the provider is unreachable.';
      case ApiErrorKind.auth:
        return 'Your provider credentials were rejected. Reconnect in Settings.';
      case ApiErrorKind.parse:
        return 'The provider sent data this app could not read.';
      case ApiErrorKind.http:
      case ApiErrorKind.cancelled:
      case ApiErrorKind.unknown:
        return message;
    }
  }

  @override
  String toString() => 'ApiException(${kind.name}, $statusCode): $message';
}
