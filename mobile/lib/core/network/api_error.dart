import 'package:dio/dio.dart';

/// High-level, user-safe categories of API/network failures.
enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  rateLimited,
  server,
  cancelled,
  invalidResponse,
  unknown,
}

/// A user-safe description of an API/network failure.
///
/// Never contains stack traces, request details, or internal server info.
class ApiFailure {
  final ApiErrorType type;
  final String message;
  const ApiFailure(this.type, this.message);

  @override
  String toString() => message;
}

/// Maps an arbitrary error (typically a [DioException]) to a user-safe
/// [ApiFailure].
///
/// Rules:
///  - network / timeout / certificate errors → friendly connectivity messages.
///  - 401/403/404/429/5xx → mapped messages (preferring the server's `message`
///    body field when present).
///  - cancelled → "Request cancelled".
///  - any other error → [fallback] (or a sanitized message if one exists).
ApiFailure mapApiError(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is ApiFailure) return error;

  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiFailure(
          ApiErrorType.timeout,
          'Request timed out. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const ApiFailure(
          ApiErrorType.network,
          'No internet connection. Please check your network and try again.',
        );
      case DioExceptionType.badCertificate:
        return const ApiFailure(
          ApiErrorType.network,
          'Secure connection failed. Please try again.',
        );
      case DioExceptionType.cancel:
        return const ApiFailure(ApiErrorType.cancelled, 'Request cancelled.');
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final body = error.response?.data;
        final bodyMessage = (body is Map && body['message'] != null)
            ? body['message'].toString()
            : null;
        switch (status) {
          case 401:
            return ApiFailure(
              ApiErrorType.unauthorized,
              bodyMessage ?? 'Your session has expired. Please sign in again.',
            );
          case 403:
            return ApiFailure(
              ApiErrorType.forbidden,
              bodyMessage ?? 'You don\u2019t have permission to do that.',
            );
          case 404:
            return ApiFailure(
              ApiErrorType.notFound,
              bodyMessage ?? 'Not found.',
            );
          case 429:
            return ApiFailure(
              ApiErrorType.rateLimited,
              bodyMessage ?? 'Too many requests. Please slow down and try again.',
            );
          default:
            if (status != null && status >= 500) {
              return ApiFailure(
                ApiErrorType.server,
                bodyMessage ?? 'Server error. Please try again later.',
              );
            }
            return ApiFailure(ApiErrorType.unknown, bodyMessage ?? fallback);
        }
      case DioExceptionType.unknown:
        // e.g. a raw SocketException wrapped by Dio
        final cause = error.error;
        if (cause != null && cause.toString().contains('SocketException')) {
          return const ApiFailure(
            ApiErrorType.network,
            'No internet connection. Please check your network and try again.',
          );
        }
        return ApiFailure(ApiErrorType.unknown, fallback);
    }
  }

  // Non-Dio error: surface a sanitized message, or fall back.
  final msg =
      error.toString().replaceFirst(RegExp(r'^(Exception|Error):\s*'), '');
  if (msg.isNotEmpty && msg != 'Exception' && msg != 'Error') {
    return ApiFailure(ApiErrorType.unknown, msg);
  }
  return ApiFailure(ApiErrorType.unknown, fallback);
}
