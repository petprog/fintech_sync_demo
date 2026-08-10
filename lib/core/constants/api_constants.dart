/// API configuration constants.
///
/// [Interview note]: In a real app, the base URL would come from a build
/// flavor or environment variable, not a hardcoded constant. This is
/// simplified for the demo but the DI layer supports swapping environments.
class ApiConstants {
  ApiConstants._();

  /// Mock server base URL — in production this would be injected via
  /// build flavors (--dart-define=API_BASE_URL=...).
  static const String baseUrl = 'https://api.demo-fintech.app/v1';

  /// Timeout configurations.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);

  /// Retry configuration for the retry interceptor.
  static const int maxRetries = 3;
  static const Duration initialRetryDelay = Duration(seconds: 1);

  /// Endpoints.
  static const String transactions = '/transactions';
  static const String transactionById = '/transactions/{id}';
  static const String syncTransaction = '/sync/transactions';
  static const String wallets = '/wallets';
  static const String auth = '/auth';
  static const String refreshToken = '/auth/refresh';
  static const String verifyPayment = '/payments/verify';
  static const String notifications = '/notifications';

  /// Pagination defaults.
  static const int defaultPageSize = 30;

  /// Headers.
  static const String authorizationHeader = 'Authorization';
  static const String idempotencyKeyHeader = 'X-Idempotency-Key';
  static const String contentType = 'application/json';
}
