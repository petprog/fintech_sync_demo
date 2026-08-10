import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/sync_queue_entry.dart';

/// Repository contract for the sync queue (Outbox).
///
/// [Interview note]: This repository manages the outbox table. The SyncEngine
/// calls `dequeueNext()` in a loop to drain pending mutations. The repository
/// is separate from TransactionRepository to maintain single-responsibility:
/// TransactionRepository handles CRUD, SyncRepository handles the queue.
abstract class SyncRepository {
  /// Add a mutation to the sync queue.
  Future<Either<Failure, SyncQueueEntry>> enqueue(SyncQueueEntry entry);

  /// Get the next entry to sync (oldest by localSequence).
  Future<Either<Failure, SyncQueueEntry?>> dequeueNext();

  /// Mark an entry as successfully synced (remove from queue).
  Future<Either<Failure, Unit>> markSynced(int localSequence);

  /// Mark an entry as failed and increment retry count.
  Future<Either<Failure, Unit>> markFailed(int localSequence);

  /// Get current queue depth (number of pending entries).
  Future<int> getQueueDepth();

  /// Watch queue depth as a reactive stream (for debug UI).
  Stream<int> watchQueueDepth();

  /// Get all pending entries (for inspection/debugging).
  Future<List<SyncQueueEntry>> getAllPending();
}
