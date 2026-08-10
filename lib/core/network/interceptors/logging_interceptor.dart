import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Request/response logger — active only in debug builds.
///
/// [Interview note]: Never log sensitive data (tokens, PINs, account numbers)
/// in production. This interceptor is gated behind `kDebugMode` and redacts
/// the Authorization header value.
@lazySingleton
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
      if (sanitizedHeaders.containsKey('Authorization')) {
        sanitizedHeaders['Authorization'] = '***REDACTED***';
      }

      developer.log(
        '→ ${options.method} ${options.uri}\n'
        '  Headers: $sanitizedHeaders\n'
        '  Data: ${options.data}',
        name: 'HTTP',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        '← ${response.statusCode} ${response.requestOptions.uri}\n'
        '  Data: ${_truncate(response.data.toString(), 500)}',
        name: 'HTTP',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        '✗ ${err.type} ${err.requestOptions.uri}\n'
        '  Message: ${err.message}\n'
        '  Response: ${err.response?.data}',
        name: 'HTTP',
        level: 900,
      );
    }
    handler.next(err);
  }

  String _truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}... [truncated]';
  }
}
