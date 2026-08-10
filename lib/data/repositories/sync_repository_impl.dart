import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/sync_queue_entry.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/local/drift/app_database.dart';

@LazySingleton(as: SyncRepository)
class SyncRepositoryImpl implements SyncRepository {
  final AppDatabase _database;

  SyncRepositoryImpl(this._database);

  @override
  Future<Either<Failure, SyncQueueEntry>> enqueue(SyncQueueEntry entry) async {
    try {
      await _database
          .into(_database.syncQueueItems)
          .insert(
            SyncQueueItemsCompanion.insert(
              entityId: entry.entityId,
              entityType: entry.entityType,
              mutationType: entry.mutationType.name,
              payload: entry.payload,
              lastKnownServerVersion: entry.lastKnownServerVersion,
              createdAt: entry.createdAt,
            ),
          );
      return Right(entry);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to enqueue sync entry: $e'));
    }
  }

  @override
  Future<Either<Failure, SyncQueueEntry?>> dequeueNext() async {
    try {
      final item = await _database.getNextSyncEntry();
      if (item == null) return const Right(null);
      return Right(_itemToEntry(item));
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to dequeue: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markSynced(int localSequence) async {
    try {
      await _database.removeSyncEntry(localSequence);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to mark synced: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markFailed(int localSequence) async {
    try {
      await _database.incrementRetryCount(localSequence);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to mark failed: $e'));
    }
  }

  @override
  Future<int> getQueueDepth() => _database.getSyncQueueDepth();

  @override
  Stream<int> watchQueueDepth() => _database.watchSyncQueueDepth();

  @override
  Future<List<SyncQueueEntry>> getAllPending() async {
    final items = await _database.getAllSyncEntries();
    return items.map(_itemToEntry).toList();
  }

  SyncQueueEntry _itemToEntry(SyncQueueItem item) {
    return SyncQueueEntry(
      localSequence: item.localSequence,
      entityId: item.entityId,
      entityType: item.entityType,
      mutationType: item.mutationType == 'create'
          ? MutationType.create
          : MutationType.update,
      payload: item.payload,
      lastKnownServerVersion: item.lastKnownServerVersion,
      createdAt: item.createdAt,
      retryCount: item.retryCount,
    );
  }
}
