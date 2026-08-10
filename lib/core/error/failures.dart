library;

/// Application-wide failure types following the sealed class pattern.
///
/// Each failure type maps to a specific error domain in the app.
/// [Interview note]: Using sealed classes (via Freezed) for failures
/// enables exhaustive pattern matching in the UI layer, ensuring
/// every error case is handled explicitly.
///
/// Trade-off: We could use a single Failure class with an error code enum,
/// but typed failures carry domain-specific data (e.g., `statusCode` on
/// ServerFailure) that a generic approach would lose.
import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

/// Remote server returned a non-success response.
class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure({
    required super.message,
    super.code,
    this.statusCode,
  });

  @override
  List<Object?> get props => [message, code, statusCode];
}

/// Local cache read/write failed (Drift, Hive, or SecureStorage).
class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

/// Device is offline or network is unreachable.
class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'No internet connection',
    super.code,
  });
}

/// Authentication or authorization error.
class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code});
}

/// Sync engine encountered an error during queue drain.
///
/// [Interview note]: Separating SyncFailure from ServerFailure is deliberate.
/// A sync failure may be caused by a conflict (not an HTTP error), and the
/// resolution strategy depends on the conflict type, not the transport layer.
class SyncFailure extends Failure {
  final String? entityId;
  final SyncFailureType type;

  const SyncFailure({
    required super.message,
    super.code,
    this.entityId,
    this.type = SyncFailureType.unknown,
  });

  @override
  List<Object?> get props => [message, code, entityId, type];
}

enum SyncFailureType {
  /// Server version differs from local lastKnownServerVersion.
  conflict,

  /// Retries exhausted — manual intervention needed.
  retriesExhausted,

  /// Payload validation failed server-side.
  validationError,

  /// Unknown sync error.
  unknown,
}

/// Platform channel call failed.
class PlatformFailure extends Failure {
  const PlatformFailure({required super.message, super.code});
}
