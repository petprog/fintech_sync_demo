import 'dart:math';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../constants/api_constants.dart';

/// Retry interceptor with exponential backoff and jitter.
///
/// [Interview note — Why exponential backoff with jitter?]:
/// Without jitter, if a server goes down and 1000 clients all start
/// retrying at 1s, 2s, 4s intervals, they create "retry storms" at
/// each interval — the load is still synchronized. Adding random jitter
/// (±50% of the delay) decorrelates the retries, spreading load more
/// evenly and giving the server time to recover.
///
/// Formula: delay = min(initialDelay * 2^attempt, maxDelay) * (0.5 + random(0.5))
@lazySingleton
class RetryInterceptor extends Interceptor {
  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  final Random _random = Random();

  RetryInterceptor({
    this.maxRetries = ApiConstants.maxRetries,
    this.initialDelay = ApiConstants.initialRetryDelay,
    this.maxDelay = const Duration(seconds: 30),
  });

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final attempt = _getRetryAttempt(err.requestOptions);

    if (!_shouldRetry(err, attempt)) {
      return handler.next(err);
    }

    // Calculate delay with exponential backoff + jitter
    final baseDelay = initialDelay.inMilliseconds * pow(2, attempt);
    final cappedDelay = min(baseDelay, maxDelay.inMilliseconds);
    final jitteredDelay = (cappedDelay * (0.5 + _random.nextDouble() * 0.5)).toInt();

    await Future<void>.delayed(Duration(milliseconds: jitteredDelay));

    // Retry the request
    try {
      err.requestOptions.extra['retryAttempt'] = attempt + 1;

      final dio = Dio(BaseOptions(
        baseUrl: err.requestOptions.baseUrl,
      ));

      final response = await dio.request(
        err.requestOptions.path,
        data: err.requestOptions.data,
        queryParameters: err.requestOptions.queryParameters,
        options: Options(
          method: err.requestOptions.method,
          headers: err.requestOptions.headers,
          extra: err.requestOptions.extra,
        ),
      );

      return handler.resolve(response);
    } on DioException catch (e) {
      // If this retry also fails, let it flow through the interceptor chain again
      return handler.next(e);
    }
  }

  bool _shouldRetry(DioException err, int attempt) {
    if (attempt >= maxRetries) return false;

    // Retry on network errors (timeout, connection refused)
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }

    // Retry on server errors (5xx) — these are transient
    final statusCode = err.response?.statusCode;
    if (statusCode != null && statusCode >= 500) {
      return true;
    }

    // Respect Retry-After header if present
    final retryAfter = err.response?.headers.value('Retry-After');
    if (retryAfter != null) {
      return true;
    }

    // Do NOT retry on client errors (4xx except 429 Too Many Requests)
    if (statusCode == 429) return true;

    return false;
  }

  int _getRetryAttempt(RequestOptions options) {
    return (options.extra['retryAttempt'] as int?) ?? 0;
  }
}
