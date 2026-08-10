import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/conflict_result.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/usecases/resolve_conflict_usecase.dart';
import '../datasources/local/drift/app_database.dart';
import '../datasources/remote/mock/mock_transaction_datasource.dart';
import '../models/transaction_model.dart';
import 'sync_state.dart';

/// The offline-first sync engine — the centerpiece of this portfolio project.
///
/// ╔══════════════════════════════════════════════════════════════════════════╗
/// ║  INTERVIEW-READY ARCHITECTURE OVERVIEW                                ║
/// ╠══════════════════════════════════════════════════════════════════════════╣
/// ║                                                                        ║
/// ║  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐         ║
/// ║  │   UI     │    │ Local DB │    │  Sync    │    │ Remote   │         ║
/// ║  │ (BLoC)   │───▶│ (Drift)  │◀──▶│  Queue   │───▶│  API     │         ║
/// ║  └──────────┘    └──────────┘    └──────────┘    └──────────┘         ║
/// ║       │                                               │               ║
/// ║       │◀─────────── Reactive Stream ─────────────────│               ║
/// ║                                                                        ║
/// ║  Flow:                                                                 ║
/// ║  1. User creates/edits a transaction in the UI.                       ║
/// ║  2. BLoC calls the repository, which writes to Drift + SyncQueue     ║
/// ║     in a single atomic transaction (Outbox pattern).                   ║
/// ║  3. The UI immediately reflects the change (local-first).             ║
/// ║  4. This SyncEngine listens for connectivity changes.                 ║
/// ║  5. When online, it drains the SyncQueue FIFO, pushing each entry    ║
/// ║     to the remote API with an idempotency key.                        ║
/// ║  6. On success: removes the queue entry, updates local version.       ║
/// ║  7. On conflict: invokes ResolveConflictUseCase.                     ║
/// ║  8. On failure: increments retry count, re-queues with backoff.      ║
/// ║                                                                        ║
/// ╚══════════════════════════════════════════════════════════════════════════╝
///
/// ## Why this architecture?
///
/// ### Why Outbox Pattern (not direct API calls)?
/// Direct API calls fail silently when offline. The user thinks their
/// transaction was saved, but it's lost. The Outbox guarantees every
/// local mutation will eventually be pushed to the server — or explicitly
/// flagged as failed for the user to address.
///
/// ### Why FIFO order (not parallel)?
/// A "create" must be synced before an "update" to the same entity.
/// Parallel sync could reorder them, causing the server to reject the
/// update ("entity not found"). Sequential sync is slower but correct.
///
/// ### Why monotonic sequence (not timestamps)?
/// Two mutations in the same millisecond would have identical timestamps.
/// A monotonic auto-increment guarantees strict ordering without clock issues.
///
/// ### Why idempotency keys?
/// If the network drops after the server processes our request but before
/// we receive the response, we'll retry. The idempotency key (transaction UUID)
/// tells the server "I already processed this — return the existing result."
/// Without this, retries could double-submit a payment. For fintech, this
/// is non-negotiable.
@lazySingleton
class SyncEngine {
  final AppDatabase _database;
  final MockTransactionDatasource _remoteDatasource;
  final ResolveConflictUseCase _resolveConflictUseCase;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final _stateController = StreamController<SyncState>.broadcast();
  bool _isSyncing = false;
  bool _isDisposed = false;

  SyncEngine({
    required AppDatabase database,
    required MockTransactionDatasource remoteDatasource,
    required ResolveConflictUseCase resolveConflictUseCase,
    Connectivity? connectivity,
  }) : _database = database,
       _remoteDatasource = remoteDatasource,
       _resolveConflictUseCase = resolveConflictUseCase,
       _connectivity = connectivity ?? Connectivity();

  /// Stream of sync state changes for the UI.
  Stream<SyncState> get stateStream => _stateController.stream;

  /// Start listening for connectivity changes and auto-sync.
  void start() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      final isConnected = results.any((r) => r != ConnectivityResult.none);
      if (isConnected && !_isSyncing) {
        drainQueue();
      }
    });
  }

  /// Stop listening for connectivity changes.
  void stop() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// Manually trigger a sync attempt (e.g., pull-to-refresh).
  Future<void> drainQueue() async {
    if (_isSyncing || _isDisposed) return;
    _isSyncing = true;

    final stopwatch = Stopwatch()..start();

    try {
      final totalDepth = await _database.getSyncQueueDepth();
      if (totalDepth == 0) {
        _emitState(const SyncState.idle(queueDepth: 0));
        return;
      }

      var syncedCount = 0;
      var remaining = totalDepth;

      _emitState(SyncState.syncing(remaining: remaining, total: totalDepth));

      while (true) {
        // ── Get next queue entry ────────────────────────────────────────
        final entry = await _database.getNextSyncEntry();
        if (entry == null) break;

        _emitState(
          SyncState.syncing(
            remaining: remaining,
            total: totalDepth,
            currentEntityId: entry.entityId,
          ),
        );

        // ── Update transaction sync status to "syncing" ─────────────────
        await _updateTransactionSyncStatus(entry.entityId, SyncStatus.syncing);

        // ── Push to remote API ──────────────────────────────────────────
        try {
          final result = await _remoteDatasource.syncTransaction(
            entityId: entry.entityId,
            mutationType: entry.mutationType,
            payload: json.decode(entry.payload) as Map<String, dynamic>,
            lastKnownServerVersion: entry.lastKnownServerVersion,
            // The entity UUID IS the idempotency key — this is the standard
            // pattern used by Stripe and other payment APIs.
            idempotencyKey: entry.entityId,
          );

          if (result['success'] == true) {
            // ── Success ─────────────────────────────────────────────────
            await _database.removeSyncEntry(entry.localSequence);
            await _updateTransactionSyncStatus(
              entry.entityId,
              SyncStatus.synced,
              serverVersion: result['server_version'] as int?,
            );
            syncedCount++;
          } else if (result['conflict'] == true) {
            // ── Conflict detected ───────────────────────────────────────
            await _handleConflict(
              entry: entry,
              serverData: result['server_data'] as Map<String, dynamic>,
              serverVersion: result['server_version'] as int,
            );
          } else {
            // ── Server rejected — mark as failed ────────────────────────
            await _database.incrementRetryCount(entry.localSequence);
            await _updateTransactionSyncStatus(
              entry.entityId,
              SyncStatus.failed,
            );

            // Max retries check
            if (entry.retryCount >= 5) {
              await _database.removeSyncEntry(entry.localSequence);
              _emitState(
                SyncState.error(
                  message: 'Entry ${entry.entityId} failed after 5 retries',
                  queueDepth: remaining - 1,
                ),
              );
            }
          }
        } catch (e) {
          // ── Network error ─────────────────────────────────────────────
          await _database.incrementRetryCount(entry.localSequence);
          await _updateTransactionSyncStatus(entry.entityId, SyncStatus.failed);
          // Don't continue draining — we're probably offline again
          _emitState(
            SyncState.error(
              message: 'Network error: $e',
              queueDepth: remaining,
            ),
          );
          break;
        }

        remaining--;
      }

      stopwatch.stop();
      _emitState(
        SyncState.completed(
          duration: stopwatch.elapsed,
          syncedCount: syncedCount,
        ),
      );

      // After a short delay, transition back to idle with the final stats
      await Future.delayed(const Duration(seconds: 2));
      final finalDepth = await _database.getSyncQueueDepth();
      _emitState(
        SyncState.idle(
          queueDepth: finalDepth,
          lastSyncDuration: stopwatch.elapsed,
        ),
      );
    } catch (e) {
      _emitState(SyncState.error(message: 'Sync engine error: $e'));
    } finally {
      _isSyncing = false;
    }
  }

  /// Handle a conflict between local and server versions.
  ///
  /// [Interview note — Conflict Resolution Flow]:
  /// 1. Parse both local and server versions into domain entities.
  /// 2. Call ResolveConflictUseCase with field-level merge strategy.
  /// 3. If auto-resolved: update local DB with merged version, remove from queue.
  /// 4. If manual resolution needed: emit SyncConflict state for the UI to handle.
  Future<void> _handleConflict({
    required SyncQueueItem entry,
    required Map<String, dynamic> serverData,
    required int serverVersion,
  }) async {
    // Parse both versions into domain entities
    final localData = json.decode(entry.payload) as Map<String, dynamic>;
    final localModel = TransactionModel.fromJson(localData);
    final serverModel = TransactionModel.fromJson(serverData);
    final localEntity = localModel.toEntity();
    final serverEntity = serverModel.toEntity().copyWith(
      serverVersion: serverVersion,
    );

    // Attempt field-level merge resolution
    final result = _resolveConflictUseCase(
      localVersion: localEntity,
      serverVersion: serverEntity,
      strategy: ConflictStrategy.fieldLevelMerge,
    );

    result.fold(
      (failure) async {
        // Resolution itself failed — mark as conflict
        await _updateTransactionSyncStatus(entry.entityId, SyncStatus.conflict);
        _emitState(
          SyncState.conflict(
            entityId: entry.entityId,
            localData: localData,
            serverData: serverData,
            conflictingFields: ['unknown'],
          ),
        );
      },
      (conflictResult) async {
        switch (conflictResult) {
          case ConflictResolved(:final mergedTransaction):
            final mergedModel = TransactionModel.fromEntity(mergedTransaction);
            await _database.upsertTransaction(
              _transactionModelToCompanion(mergedModel),
            );
            await _database.removeSyncEntry(entry.localSequence);
          case ConflictRequiresManualResolution(:final conflictingFields):
            await _updateTransactionSyncStatus(
              entry.entityId,
              SyncStatus.conflict,
            );
            _emitState(
              SyncState.conflict(
                entityId: entry.entityId,
                localData: localData,
                serverData: serverData,
                conflictingFields: conflictingFields,
              ),
            );
        }
      },
    );
  }

  /// Update a transaction's sync status in the local DB.
  Future<void> _updateTransactionSyncStatus(
    String entityId,
    SyncStatus status, {
    int? serverVersion,
  }) async {
    final existing = await _database.getTransactionById(entityId);
    if (existing != null) {
      await _database.upsertTransaction(
        TransactionItemsCompanion(
          id: Value(existing.id),
          amount: Value(existing.amount),
          currency: Value(existing.currency),
          type: Value(existing.type),
          status: Value(existing.status),
          description: Value(existing.description),
          note: Value(existing.note),
          tags: Value(existing.tags),
          counterparty: Value(existing.counterparty),
          category: Value(existing.category),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(DateTime.now()),
          syncStatus: Value(status.name),
          serverVersion: Value(serverVersion ?? existing.serverVersion),
          walletId: Value(existing.walletId),
        ),
      );
    }
  }

  TransactionItemsCompanion _transactionModelToCompanion(
    TransactionModel model,
  ) {
    return TransactionItemsCompanion(
      id: Value(model.id),
      amount: Value(model.amount),
      currency: Value(model.currency),
      type: Value(model.type),
      status: Value(model.status),
      description: Value(model.description),
      note: Value(model.note),
      tags: Value(json.encode(model.tags)),
      counterparty: Value(model.counterparty),
      category: Value(model.category),
      createdAt: Value(model.createdAt),
      updatedAt: Value(model.updatedAt),
      syncStatus: Value(model.syncStatus),
      serverVersion: Value(model.serverVersion),
      walletId: Value(model.walletId),
    );
  }

  void _emitState(SyncState state) {
    if (!_isDisposed) {
      _stateController.add(state);
    }
  }

  /// Clean up resources.
  void dispose() {
    _isDisposed = true;
    stop();
    _stateController.close();
  }
}
