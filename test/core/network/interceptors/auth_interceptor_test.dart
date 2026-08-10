import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/core/network/interceptors/auth_interceptor.dart';
import 'package:fintech_sync_demo/data/datasources/local/secure/secure_storage_datasource.dart';

class MockSecureStorageDatasource extends Mock
    implements SecureStorageDatasource {}

class MockRequestInterceptorHandler extends Mock
    implements RequestInterceptorHandler {}

class MockErrorInterceptorHandler extends Mock
    implements ErrorInterceptorHandler {}

void main() {
  late MockSecureStorageDatasource mockStorage;
  late AuthInterceptor interceptor;

  setUp(() {
    mockStorage = MockSecureStorageDatasource();
    interceptor = AuthInterceptor(mockStorage);
  });

  group('AuthInterceptor', () {
    test(
      'onRequest attaches Authorization header when token is present',
      () async {
        when(
          () => mockStorage.getAccessToken(),
        ).thenAnswer((_) async => 'valid_token_123');

        final options = RequestOptions(path: '/transactions');
        final handler = MockRequestInterceptorHandler();

        interceptor.onRequest(options, handler);

        // Allow microtask resolution for secure storage read
        await Future<void>.delayed(Duration.zero);

        expect(options.headers['Authorization'], 'Bearer valid_token_123');
        verify(() => handler.next(options)).called(1);
      },
    );

    test('onRequest skips token for refreshUrl', () async {
      final options = RequestOptions(path: '/auth/refresh');
      final handler = MockRequestInterceptorHandler();

      interceptor.onRequest(options, handler);

      expect(options.headers.containsKey('Authorization'), false);
      verify(() => handler.next(options)).called(1);
    });
  });
}
