import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/data/datasources/local/drift/app_database.dart';
import 'package:fintech_sync_demo/data/repositories/transaction_repository_impl.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';

class MockAppDatabase extends Mock implements AppDatabase {}

void main() {
  late MockAppDatabase mockDb;
  late TransactionRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      TransactionItemsCompanion.insert(
        id: 'dummy',
        amount: 0.0,
        type: 'debit',
        status: 'pending',
        description: 'dummy',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    registerFallbackValue(
      SyncQueueItemsCompanion.insert(
        entityId: 'dummy',
        entityType: 'transaction',
        mutationType: 'create',
        payload: '{}',
        lastKnownServerVersion: 0,
        createdAt: DateTime.now(),
      ),
    );
  });

  setUp(() {
    mockDb = MockAppDatabase();
    repository = TransactionRepositoryImpl(mockDb);
  });

  test('getTransactions calls database getTransactionsPaginated', () async {
    when(
      () => mockDb.getTransactionsPaginated(cursor: null, limit: 30),
    ).thenAnswer((_) async => []);

    final result = await repository.getTransactions();

    expect(result.isRight(), true);
    verify(
      () => mockDb.getTransactionsPaginated(cursor: null, limit: 30),
    ).called(1);
  });

  test('createTransaction performs atomic insertAndEnqueueSync', () async {
    final now = DateTime.now();
    final tx = TransactionEntity(
      id: 'tx-new',
      amount: 3000.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.pending,
      description: 'New Transaction',
      createdAt: now,
      updatedAt: now,
    );

    when(
      () => mockDb.insertTransactionAndEnqueueSync(
        transaction: any(named: 'transaction'),
        syncEntry: any(named: 'syncEntry'),
      ),
    ).thenAnswer((_) async {});

    final result = await repository.createTransaction(tx);

    expect(result.isRight(), true);
    verify(
      () => mockDb.insertTransactionAndEnqueueSync(
        transaction: any(named: 'transaction'),
        syncEntry: any(named: 'syncEntry'),
      ),
    ).called(1);
  });
}
