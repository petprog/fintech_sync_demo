import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../constants/api_constants.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';

/// Configured Dio HTTP client with the interceptor stack.
///
/// [Interview note — Interceptor order matters]:
/// 1. LoggingInterceptor (first): logs raw request before any modification.
/// 2. AuthInterceptor: attaches Bearer token, handles 401 refresh-and-retry.
/// 3. RetryInterceptor (last): retries on network errors with exponential backoff.
///
/// The auth interceptor is intentionally placed before retry so that if a
/// 401 triggers a token refresh, the retry interceptor doesn't also try to
/// retry the original failed request (which would still have a stale token).
@module
abstract class DioModule {
  @lazySingleton
  Dio dio(
    AuthInterceptor authInterceptor,
    RetryInterceptor retryInterceptor,
    LoggingInterceptor loggingInterceptor,
  ) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: {
          'Content-Type': ApiConstants.contentType,
          'Accept': ApiConstants.contentType,
        },
      ),
    );

    dio.interceptors.addAll([
      loggingInterceptor,
      authInterceptor,
      retryInterceptor,
    ]);

    return dio;
  }
}
