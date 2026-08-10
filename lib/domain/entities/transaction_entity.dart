import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction_entity.freezed.dart';

/// Sync status for a transaction in the local-first architecture.
///
/// [Interview note]: This enum is the key to the offline UX. Every
/// transaction row in the UI shows a colored chip reflecting its sync state.
/// The state machine is:
///
///   pending → syncing → synced (happy path)
///   pending → syncing → conflict → (manual resolve) → synced
///   pending → syncing → failed → (retry) → syncing → ...
///
/// Note: `pending` is the *initial* state for locally-created transactions.
/// A transaction fetched from the server starts as `synced`.
enum SyncStatus {
  /// Written locally, not yet sent to server.
  pending,

  /// Currently being transmitted to the server.
  syncing,

  /// Server acknowledged and versions match.
  synced,

  /// Server version differs from local — needs resolution.
  conflict,

  /// Sync attempt failed (network error, validation error, etc.).
  failed,
}

/// Transaction status from the business domain.
enum TransactionStatus {
  pending,
  completed,
  failed,
  refunded,
}

/// Transaction type.
enum TransactionType {
  credit,
  debit,
}

/// Domain entity for a financial transaction.
///
/// [Interview note]: This is a Freezed immutable value object. We use
/// Freezed rather than hand-written `==`/`hashCode` because:
/// 1. Eliminates boilerplate for 15+ fields.
/// 2. `copyWith` makes state transitions clean (e.g., `tx.copyWith(syncStatus: SyncStatus.synced)`).
/// 3. Generated `toString()` aids debugging.
/// 4. Sealed unions (used in ConflictResult) get exhaustive pattern matching.
///
/// Trade-off: Freezed adds build_runner overhead (~2s for this file).
/// For a 3-field class, hand-written is faster. For 15+ fields, Freezed wins.
@freezed
abstract class TransactionEntity with _$TransactionEntity {
  const factory TransactionEntity({
    /// Client-generated UUID — serves as the idempotency key for sync.
    /// [Interview note]: Using client-generated UUIDs instead of server
    /// auto-increment IDs is critical for offline-first. The client can
    /// create records without server coordination, and the UUID becomes
    /// the dedupe key on the server to prevent double-submission.
    required String id,

    required double amount,
    required String currency,
    required TransactionType type,
    required TransactionStatus status,

    /// Free-text description (e.g., "Uber ride payment").
    required String description,

    /// User-editable note — a "safe" field for field-level merge.
    @Default('') String note,

    /// User-editable tags — a "safe" field for field-level merge.
    @Default([]) List<String> tags,

    /// Counterparty name or identifier.
    @Default('') String counterparty,

    /// Category for UI grouping.
    @Default('general') String category,

    required DateTime createdAt,
    required DateTime updatedAt,

    /// Current sync status against the remote server.
    @Default(SyncStatus.synced) SyncStatus syncStatus,

    /// Server's version counter for this record. Used for conflict detection.
    /// When we send an update, we include this as `lastKnownServerVersion`.
    /// If the server's current version != our `lastKnownServerVersion`,
    /// the server responds with a conflict.
    @Default(0) int serverVersion,

    /// The wallet this transaction belongs to.
    String? walletId,
  }) = _TransactionEntity;
}
