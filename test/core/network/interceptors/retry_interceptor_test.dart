import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/core/network/interceptors/retry_interceptor.dart';

class MockErrorInterceptorHandler extends Mock
    implements ErrorInterceptorHandler {}

void main() {
  group('RetryInterceptor', () {
    test('does not retry when response is 400 Bad Request', () async {
      final interceptor = RetryInterceptor(maxRetries: 3);
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 400),
        type: DioExceptionType.badResponse,
      );
      final handler = MockErrorInterceptorHandler();

      interceptor.onError(error, handler);

      verify(() => handler.next(error)).called(1);
    });

    test('invokes handler.next when max retries exceeded', () async {
      final interceptor = RetryInterceptor(maxRetries: 0);
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );
      final handler = MockErrorInterceptorHandler();

      interceptor.onError(error, handler);

      verify(() => handler.next(error)).called(1);
    });
  });
}
