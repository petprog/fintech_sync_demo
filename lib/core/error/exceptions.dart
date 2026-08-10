library;

/// Exception types thrown at the data layer, caught and mapped to [Failure]s
/// at the repository boundary.
///
/// [Interview note]: Exceptions are thrown; Failures are returned.
/// The repository implementation catches these exceptions and returns
/// `Either<Failure, T>`, ensuring the domain and presentation layers
/// never deal with exceptions directly.

class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const ServerException({
    required this.message,
    this.statusCode,
    this.code,
  });

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class CacheException implements Exception {
  final String message;
  final String? code;

  const CacheException({required this.message, this.code});

  @override
  String toString() => 'CacheException: $message';
}

class NetworkException implements Exception {
  final String message;

  const NetworkException({this.message = 'No internet connection'});

  @override
  String toString() => 'NetworkException: $message';
}

class AuthException implements Exception {
  final String message;
  final String? code;

  const AuthException({required this.message, this.code});

  @override
  String toString() => 'AuthException($code): $message';
}

class SyncException implements Exception {
  final String message;
  final String? entityId;

  const SyncException({required this.message, this.entityId});

  @override
  String toString() => 'SyncException($entityId): $message';
}
