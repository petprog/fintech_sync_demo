import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/local/drift/app_database.dart';
import '../models/transaction_model.dart';

/// Local-first transaction repository implementation.
///
/// [Interview note]: This repo reads from and writes to the local Drift DB.
/// It never calls the remote API directly — that's the SyncEngine's job.
/// This enforces the "local DB is the single source of truth" principle.
@LazySingleton(as: TransactionRepository)
class TransactionRepositoryImpl implements TransactionRepository {
  final AppDatabase _database;

  TransactionRepositoryImpl(this._database);

  @override
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    String? cursor,
    int limit = 30,
  }) async {
    try {
      final items = await _database.getTransactionsPaginated(
        cursor: cursor,
        limit: limit,
      );
      return Right(items.map(_itemToEntity).toList());
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to get transactions: $e'));
    }
  }

  @override
  Future<Either<Failure, TransactionEntity>> getTransactionById(
      String id) async {
    try {
      final item = await _database.getTransactionById(id);
      if (item == null) {
        return Left(CacheFailure(message: 'Transaction not found: $id'));
      }
      return Right(_itemToEntity(item));
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to get transaction: $e'));
    }
  }

  @override
  Future<Either<Failure, TransactionEntity>> createTransaction(
      TransactionEntity transaction) async {
    try {
      final now = DateTime.now();
      final entity = transaction.copyWith(
        syncStatus: SyncStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      // ── Atomic write: transaction + sync queue entry ────────────────
      await _database.insertTransactionAndEnqueueSync(
        transaction: _entityToCompanion(entity),
        syncEntry: SyncQueueItemsCompanion.insert(
          entityId: entity.id,
          entityType: 'transaction',
          mutationType: 'create',
          payload: json.encode(TransactionModel.fromEntity(entity).toJson()),
          lastKnownServerVersion: entity.serverVersion,
          createdAt: now,
        ),
      );

      return Right(entity);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to create transaction: $e'));
    }
  }

  @override
  Future<Either<Failure, TransactionEntity>> updateTransaction(
      TransactionEntity transaction) async {
    try {
      final entity = transaction.copyWith(updatedAt: DateTime.now());
      await _database.upsertTransaction(_entityToCompanion(entity));
      return Right(entity);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to update transaction: $e'));
    }
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    return _database.watchAllTransactions().map(
          (items) => items.map(_itemToEntity).toList(),
        );
  }

  @override
  Stream<TransactionEntity?> watchTransactionById(String id) {
    return _database.watchTransactionById(id).map(
          (item) => item != null ? _itemToEntity(item) : null,
        );
  }

  // ─── Mapping Helpers ──────────────────────────────────────────────────

  TransactionEntity _itemToEntity(TransactionItem item) {
    List<String> tags;
    try {
      tags = (json.decode(item.tags) as List).cast<String>();
    } catch (_) {
      tags = [];
    }

    return TransactionEntity(
      id: item.id,
      amount: item.amount,
      currency: item.currency,
      type: TransactionType.values.firstWhere(
        (e) => e.name == item.type,
        orElse: () => TransactionType.debit,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == item.status,
        orElse: () => TransactionStatus.pending,
      ),
      description: item.description,
      note: item.note,
      tags: tags,
      counterparty: item.counterparty,
      category: item.category,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt,
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == item.syncStatus,
        orElse: () => SyncStatus.pending,
      ),
      serverVersion: item.serverVersion,
      walletId: item.walletId,
    );
  }

  TransactionItemsCompanion _entityToCompanion(TransactionEntity entity) {
    return TransactionItemsCompanion(
      id: Value(entity.id),
      amount: Value(entity.amount),
      currency: Value(entity.currency),
      type: Value(entity.type.name),
      status: Value(entity.status.name),
      description: Value(entity.description),
      note: Value(entity.note),
      tags: Value(json.encode(entity.tags)),
      counterparty: Value(entity.counterparty),
      category: Value(entity.category),
      createdAt: Value(entity.createdAt),
      updatedAt: Value(entity.updatedAt),
      syncStatus: Value(entity.syncStatus.name),
      serverVersion: Value(entity.serverVersion),
      walletId: Value(entity.walletId),
    );
  }
}
