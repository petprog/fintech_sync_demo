import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../constants/api_constants.dart';
import '../../../data/datasources/local/secure/secure_storage_datasource.dart';

/// Attaches Bearer token to requests and handles 401 → refresh → retry.
///
/// [Interview note — Token Refresh Race Condition]:
/// When multiple requests hit a 401 simultaneously, we must NOT fire
/// multiple refresh requests. The `_refreshCompleter` pattern ensures
/// only one refresh runs at a time. Subsequent 401s wait on the same
/// Future and then retry with the new token.
///
/// This is a common senior-level interview question: "How do you handle
/// concurrent 401s?" The answer is a Completer-based lock.
@lazySingleton
class AuthInterceptor extends Interceptor {
  final SecureStorageDatasource _secureStorage;
  Completer<String?>? _refreshCompleter;

  AuthInterceptor(this._secureStorage);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip auth header for login/refresh endpoints
    if (options.path.contains('/auth/login') ||
        options.path.contains('/auth/refresh')) {
      return handler.next(options);
    }

    final token = await _secureStorage.getAccessToken();
    if (token != null) {
      options.headers[ApiConstants.authorizationHeader] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    // ─── 401 Handling: Refresh and Retry ────────────────────────────
    try {
      final newToken = await _refreshToken();
      if (newToken == null) {
        // Refresh failed — user must re-authenticate
        return handler.next(err);
      }

      // Retry the original request with the new token
      final options = err.requestOptions;
      options.headers[ApiConstants.authorizationHeader] = 'Bearer $newToken';

      // Create a new Dio instance to avoid interceptor recursion
      final retryDio = Dio(BaseOptions(
        baseUrl: options.baseUrl,
        headers: options.headers,
      ));

      final response = await retryDio.request(
        options.path,
        data: options.data,
        queryParameters: options.queryParameters,
        options: Options(
          method: options.method,
          headers: options.headers,
        ),
      );

      return handler.resolve(response);
    } catch (e) {
      return handler.next(err);
    }
  }

  /// Refresh the access token using the stored refresh token.
  /// Uses a Completer to prevent concurrent refresh requests.
  Future<String?> _refreshToken() async {
    // If a refresh is already in progress, wait for it
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<String?>();

    try {
      final refreshToken = await _secureStorage.getRefreshToken();
      if (refreshToken == null) {
        _refreshCompleter!.complete(null);
        return null;
      }

      // In a real app, this would call the refresh endpoint.
      // For the mock, we simulate a new token.
      //
      // final response = await Dio().post(
      //   '${ApiConstants.baseUrl}${ApiConstants.refreshToken}',
      //   data: {'refresh_token': refreshToken},
      // );
      // final newAccessToken = response.data['access_token'];
      // final newRefreshToken = response.data['refresh_token'];

      // Mock: generate a new token
      final newAccessToken =
          'mock_access_${DateTime.now().millisecondsSinceEpoch}';
      final newRefreshToken =
          'mock_refresh_${DateTime.now().millisecondsSinceEpoch}';

      await _secureStorage.saveAccessToken(newAccessToken);
      await _secureStorage.saveRefreshToken(newRefreshToken);

      _refreshCompleter!.complete(newAccessToken);
      return newAccessToken;
    } catch (e) {
      _refreshCompleter!.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
