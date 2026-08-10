import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

/// Use case: Get paginated transactions from local database.
///
/// [Interview note]: The use case is a thin orchestration layer.
/// For simple CRUD, it delegates directly to the repository.
/// For complex flows (sync, conflict resolution), it coordinates
/// multiple repositories. This keeps repositories focused on
/// single data-source concerns.
class GetTransactionsUseCase {
  final TransactionRepository _repository;

  GetTransactionsUseCase(this._repository);

  /// [cursor]: ID of the last item from the previous page.
  /// [limit]: Number of items per page (default 30).
  Future<Either<Failure, List<TransactionEntity>>> call({
    String? cursor,
    int limit = 30,
  }) {
    return _repository.getTransactions(cursor: cursor, limit: limit);
  }
}
