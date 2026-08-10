import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/sync_queue_entry.dart';
import '../entities/transaction_entity.dart';
import '../repositories/sync_repository.dart';
import '../repositories/transaction_repository.dart';

/// Result of a single sync attempt.
class SyncAttemptResult {
  final String entityId;
  final bool success;
  final bool isConflict;
  final TransactionEntity? serverVersion;
  final String? errorMessage;

  const SyncAttemptResult({
    required this.entityId,
    required this.success,
    this.isConflict = false,
    this.serverVersion,
    this.errorMessage,
  });
}

/// Use case: Drain the sync queue and push pending mutations to the server.
///
/// [Interview note — Idempotency]:
/// Every sync request includes the transaction's client-generated UUID as
/// an `X-Idempotency-Key` header. The server uses this to deduplicate:
/// - If the server has already processed this UUID, it returns the existing
///   result (HTTP 200) instead of creating a duplicate record.
/// - This makes retries safe: if the network drops after the server processes
///   the request but before the client receives the response, the client
///   retries and gets the same result — no double payment.
///
/// This is the standard idempotency pattern used by Stripe, Square, and
/// other payment APIs.
class SyncPendingTransactionsUseCase {
  final SyncRepository _syncRepository;
  final TransactionRepository _transactionRepository;

  /// Callback for pushing a sync entry to the remote API.
  /// In production, this would be injected or called through a remote datasource.
  /// Returns the server's response including the current server version.
  final Future<SyncAttemptResult> Function(SyncQueueEntry entry) _pushToRemote;

  SyncPendingTransactionsUseCase({
    required SyncRepository syncRepository,
    required TransactionRepository transactionRepository,
    required Future<SyncAttemptResult> Function(SyncQueueEntry entry)
        pushToRemote,
  })  : _syncRepository = syncRepository,
        _transactionRepository = transactionRepository,
        _pushToRemote = pushToRemote;

  /// Drain the queue, syncing entries one at a time in FIFO order.
  ///
  /// Returns a list of results for each sync attempt.
  ///
  /// [Interview note — Why sequential, not parallel?]:
  /// We sync entries sequentially (not in parallel) because:
  /// 1. Order matters: a "create" must happen before an "update" to the same entity.
  /// 2. Conflict resolution may modify the entity, affecting subsequent queue entries.
  /// 3. Rate limiting: parallel requests risk hitting API rate limits.
  ///
  /// Trade-off: Sequential is slower. For a high-throughput app, you could
  /// batch entries by entity ID (parallel across entities, sequential within).
  /// But for a fintech POC, correctness > throughput.
  Future<Either<Failure, List<SyncAttemptResult>>> call() async {
    final results = <SyncAttemptResult>[];

    try {
      while (true) {
        // Get the next entry from the queue (oldest first by localSequence)
        final entryResult = await _syncRepository.dequeueNext();

        final entry = entryResult.fold(
          (failure) => null,
          (entry) => entry,
        );

        if (entry == null) break; // Queue is empty

        // ── Update the transaction's sync status to "syncing" ──────────
        final txResult =
            await _transactionRepository.getTransactionById(entry.entityId);
        txResult.fold(
          (failure) {}, // Transaction might have been deleted locally
          (transaction) async {
            await _transactionRepository.updateTransaction(
              transaction.copyWith(syncStatus: SyncStatus.syncing),
            );
          },
        );

        // ── Push to remote API ──────────────────────────────────────────
        try {
          final result = await _pushToRemote(entry);
          results.add(result);

          if (result.success) {
            // Remove from queue and mark transaction as synced
            await _syncRepository.markSynced(entry.localSequence);

            final currentTx = await _transactionRepository
                .getTransactionById(entry.entityId);
            currentTx.fold(
              (failure) {},
              (transaction) async {
                await _transactionRepository.updateTransaction(
                  transaction.copyWith(
                    syncStatus: SyncStatus.synced,
                    serverVersion: entry.lastKnownServerVersion + 1,
                  ),
                );
              },
            );
          } else if (result.isConflict) {
            // Mark transaction as conflicted — the SyncBloc will handle resolution
            final currentTx = await _transactionRepository
                .getTransactionById(entry.entityId);
            currentTx.fold(
              (failure) {},
              (transaction) async {
                await _transactionRepository.updateTransaction(
                  transaction.copyWith(syncStatus: SyncStatus.conflict),
                );
              },
            );
          } else {
            // Failed — increment retry count
            await _syncRepository.markFailed(entry.localSequence);

            final currentTx = await _transactionRepository
                .getTransactionById(entry.entityId);
            currentTx.fold(
              (failure) {},
              (transaction) async {
                await _transactionRepository.updateTransaction(
                  transaction.copyWith(syncStatus: SyncStatus.failed),
                );
              },
            );
          }
        } catch (e) {
          // Network error during push — mark as failed for retry
          await _syncRepository.markFailed(entry.localSequence);
          results.add(SyncAttemptResult(
            entityId: entry.entityId,
            success: false,
            errorMessage: e.toString(),
          ));
        }
      }

      return Right(results);
    } catch (e) {
      return Left(SyncFailure(
        message: 'Sync queue drain failed: $e',
        type: SyncFailureType.unknown,
      ));
    }
  }
}
