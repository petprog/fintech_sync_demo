import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_queue_entry.freezed.dart';

/// Mutation type for sync queue entries.
enum MutationType {
  create,
  update,
}

/// A queued mutation waiting to be synced to the server (Outbox pattern).
///
/// [Interview note — Outbox Pattern]:
/// Instead of calling the API directly on user action, we:
/// 1. Write the entity to the local DB.
/// 2. Write a sync queue entry in the SAME atomic transaction.
/// 3. The SyncEngine drains the queue asynchronously.
///
/// This guarantees the local DB and sync queue are always consistent.
/// If the app crashes between step 1 and step 2, neither happens (ACID).
/// If the app crashes after both, the sync engine picks up where it left off.
///
/// [Why monotonic localSequence instead of timestamps?]:
/// Timestamps can collide if two mutations happen in the same millisecond.
/// A monotonic auto-incrementing integer guarantees strict ordering without
/// clock-skew issues, which matters when the sync order must match the
/// user's intention (e.g., "create then update" must not be reordered).
@freezed
abstract class SyncQueueEntry with _$SyncQueueEntry {
  const factory SyncQueueEntry({
    /// Auto-incrementing local sequence number.
    /// Guarantees FIFO processing order in the sync engine.
    required int localSequence,

    /// The entity's UUID (e.g., transaction ID).
    required String entityId,

    /// The type of entity (e.g., "transaction", "wallet").
    required String entityType,

    /// Create or update.
    required MutationType mutationType,

    /// JSON-encoded payload of the entity at the time of mutation.
    required String payload,

    /// The server version we last knew about when this mutation was made.
    /// Used for conflict detection: if the server's version has advanced
    /// past this, someone else modified the record while we were offline.
    required int lastKnownServerVersion,

    required DateTime createdAt,

    /// How many times we've retried syncing this entry.
    @Default(0) int retryCount,
  }) = _SyncQueueEntry;
}
