import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The main Drift database for the application.
///
/// [Interview note]: Drift generates type-safe Dart code from these table
/// definitions. Queries are checked at compile time — no runtime SQL errors.
/// The `schemaVersion` tracks migrations. When we add a column or table,
/// we increment the version and add a migration step.
@DriftDatabase(tables: [TransactionItems, SyncQueueItems, WalletItems])
@lazySingleton
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Future migrations go here:
        // if (from < 2) { await m.addColumn(transactionItems, transactionItems.newColumn); }
      },
    );
  }

  // ─── Transaction Queries ──────────────────────────────────────────────

  /// Get paginated transactions, ordered by createdAt descending.
  /// Uses cursor-based pagination for stable page boundaries.
  Future<List<TransactionItem>> getTransactionsPaginated({
    String? cursor,
    int limit = 30,
  }) async {
    final query = select(transactionItems)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);

    if (cursor != null) {
      // Fetch the cursor transaction's createdAt for comparison
      final cursorTx = await (select(transactionItems)
            ..where((t) => t.id.equals(cursor)))
          .getSingleOrNull();
      if (cursorTx != null) {
        query.where((t) => t.createdAt.isSmallerThanValue(cursorTx.createdAt));
      }
    }

    return query.get();
  }

  /// Get a single transaction by ID.
  Future<TransactionItem?> getTransactionById(String id) {
    return (select(transactionItems)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Watch all transactions as a reactive stream.
  Stream<List<TransactionItem>> watchAllTransactions() {
    return (select(transactionItems)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Watch a single transaction by ID.
  Stream<TransactionItem?> watchTransactionById(String id) {
    return (select(transactionItems)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Insert or update a transaction (upsert).
  Future<void> upsertTransaction(TransactionItemsCompanion entry) {
    return into(transactionItems).insertOnConflictUpdate(entry);
  }

  /// Insert a transaction AND a sync queue entry atomically.
  ///
  /// [Interview note — Outbox Pattern Atomicity]:
  /// This is the critical method. By wrapping both inserts in a single
  /// Drift `transaction`, we guarantee that either BOTH the entity and
  /// the queue entry are written, or NEITHER is. If the app crashes
  /// between the two inserts, the entire transaction rolls back.
  ///
  /// Without atomicity, we could end up with:
  /// - A transaction in the DB but no queue entry → never synced.
  /// - A queue entry but no transaction → sync sends garbage data.
  Future<void> insertTransactionAndEnqueueSync({
    required TransactionItemsCompanion transaction,
    required SyncQueueItemsCompanion syncEntry,
  }) {
    return this.transaction(() async {
      await into(transactionItems).insertOnConflictUpdate(transaction);
      await into(syncQueueItems).insert(syncEntry);
    });
  }

  // ─── Sync Queue Queries ───────────────────────────────────────────────

  /// Get the next sync queue entry (FIFO by localSequence).
  Future<SyncQueueItem?> getNextSyncEntry() {
    return (select(syncQueueItems)
          ..orderBy([(s) => OrderingTerm.asc(s.localSequence)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Remove a sync queue entry after successful sync.
  Future<int> removeSyncEntry(int localSequence) {
    return (delete(syncQueueItems)
          ..where((s) => s.localSequence.equals(localSequence)))
        .go();
  }

  /// Increment retry count for a failed sync entry.
  Future<void> incrementRetryCount(int localSequence) async {
    final entry = await (select(syncQueueItems)
          ..where((s) => s.localSequence.equals(localSequence)))
        .getSingleOrNull();
    if (entry != null) {
      await (update(syncQueueItems)
            ..where((s) => s.localSequence.equals(localSequence)))
          .write(SyncQueueItemsCompanion(
        retryCount: Value(entry.retryCount + 1),
      ));
    }
  }

  /// Get current queue depth.
  Future<int> getSyncQueueDepth() async {
    final count = syncQueueItems.localSequence.count();
    final query = selectOnly(syncQueueItems)..addColumns([count]);
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  /// Watch queue depth as a stream.
  Stream<int> watchSyncQueueDepth() {
    final count = syncQueueItems.localSequence.count();
    final query = selectOnly(syncQueueItems)..addColumns([count]);
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  /// Get all pending sync entries.
  Future<List<SyncQueueItem>> getAllSyncEntries() {
    return (select(syncQueueItems)
          ..orderBy([(s) => OrderingTerm.asc(s.localSequence)]))
        .get();
  }

  // ─── Wallet Queries ───────────────────────────────────────────────────

  Future<WalletItem?> getWallet() {
    return (select(walletItems)..limit(1)).getSingleOrNull();
  }

  Stream<WalletItem?> watchWallet() {
    return (select(walletItems)..limit(1)).watchSingleOrNull();
  }

  Future<void> upsertWallet(WalletItemsCompanion entry) {
    return into(walletItems).insertOnConflictUpdate(entry);
  }
}

/// Open a native SQLite connection.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, StorageKeys.driftDatabaseName));
    return NativeDatabase.createInBackground(file);
  });
}
