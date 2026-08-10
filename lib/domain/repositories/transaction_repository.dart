import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/transaction_entity.dart';

/// Repository contract for transaction operations.
///
/// [Interview note — Repository Pattern]:
/// The domain layer defines this interface; the data layer implements it.
/// This inversion of dependency is the core of Clean Architecture:
/// - The domain never imports from the data layer.
/// - The data layer depends on the domain's interface.
/// - Swapping implementations (mock ↔ Firestore ↔ REST) requires zero
///   changes to business logic or UI code.
///
/// The `Either<Failure, T>` return type from dartz forces callers to
/// handle both success and failure paths explicitly. No uncaught exceptions
/// leak past the repository boundary.
abstract class TransactionRepository {
  /// Get a paginated list of transactions.
  /// [cursor] is the ID of the last item from the previous page (null for first page).
  /// [limit] defaults to 30 items per page.
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    String? cursor,
    int limit = 30,
  });

  /// Get a single transaction by ID.
  Future<Either<Failure, TransactionEntity>> getTransactionById(String id);

  /// Create a new transaction locally (offline-first).
  /// The transaction is written to the local DB with SyncStatus.pending
  /// and a sync queue entry is created atomically.
  Future<Either<Failure, TransactionEntity>> createTransaction(
    TransactionEntity transaction,
  );

  /// Update an existing transaction locally.
  /// Creates a sync queue entry for the update mutation.
  Future<Either<Failure, TransactionEntity>> updateTransaction(
    TransactionEntity transaction,
  );

  /// Watch all transactions as a reactive stream (for UI updates).
  Stream<List<TransactionEntity>> watchTransactions();

  /// Watch a single transaction by ID.
  Stream<TransactionEntity?> watchTransactionById(String id);
}
