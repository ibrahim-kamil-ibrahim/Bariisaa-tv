import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/core/network/api_error.dart';

DioException _dio(
  DioExceptionType type, {
  int? statusCode,
  dynamic data,
}) {
  return DioException(
    requestOptions: RequestOptions(path: '/test'),
    type: type,
    response: statusCode != null
        ? Response(
            requestOptions: RequestOptions(path: '/test'),
            statusCode: statusCode,
            data: data,
          )
        : null,
  );
}

void main() {
  group('mapApiError', () {
    test('connection error -> network', () {
      final f = mapApiError(_dio(DioExceptionType.connectionError));
      expect(f.type, ApiErrorType.network);
      expect(f.message, contains('internet'));
    });

    test('connection timeout -> timeout', () {
      final f = mapApiError(_dio(DioExceptionType.connectionTimeout));
      expect(f.type, ApiErrorType.timeout);
    });

    test('receive timeout -> timeout', () {
      final f = mapApiError(_dio(DioExceptionType.receiveTimeout));
      expect(f.type, ApiErrorType.timeout);
    });

    test('bad certificate -> network', () {
      final f = mapApiError(_dio(DioExceptionType.badCertificate));
      expect(f.type, ApiErrorType.network);
    });

    test('cancel -> cancelled', () {
      final f = mapApiError(_dio(DioExceptionType.cancel));
      expect(f.type, ApiErrorType.cancelled);
    });

    test('401 -> unauthorized', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 401));
      expect(f.type, ApiErrorType.unauthorized);
    });

    test('401 with server message uses that message', () {
      final f = mapApiError(
        _dio(DioExceptionType.badResponse,
            statusCode: 401, data: {'message': 'Invalid credentials'}),
      );
      expect(f.message, 'Invalid credentials');
    });

    test('403 -> forbidden', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 403));
      expect(f.type, ApiErrorType.forbidden);
    });

    test('404 -> notFound', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 404));
      expect(f.type, ApiErrorType.notFound);
    });

    test('429 -> rateLimited', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 429));
      expect(f.type, ApiErrorType.rateLimited);
    });

    test('500 -> server', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 500));
      expect(f.type, ApiErrorType.server);
    });

    test('503 -> server', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 503));
      expect(f.type, ApiErrorType.server);
    });

    test('400 with no message -> unknown fallback', () {
      final f = mapApiError(_dio(DioExceptionType.badResponse, statusCode: 400));
      expect(f.type, ApiErrorType.unknown);
      expect(f.message, contains('Something went wrong'));
    });

    test('4xx with server message surfaces that message', () {
      final f = mapApiError(
        _dio(DioExceptionType.badResponse,
            statusCode: 409, data: {'message': 'Email already registered'}),
      );
      expect(f.message, 'Email already registered');
    });

    test('non-Dio Exception -> sanitized message', () {
      final f = mapApiError(Exception('Something broke'));
      expect(f.message, 'Something broke');
    });

    test('ApiFailure passes through unchanged', () {
      const original = ApiFailure(ApiErrorType.rateLimited, 'slow down');
      final f = mapApiError(original);
      expect(identical(f, original), isTrue);
    });
  });
}
