import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/domain/entities/sync_queue_entry.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/sync_repository.dart';
import 'package:fintech_sync_demo/domain/repositories/transaction_repository.dart';
import 'package:fintech_sync_demo/domain/usecases/sync_pending_transactions_usecase.dart';

class MockSyncRepository extends Mock implements SyncRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

class FakeTransactionEntity extends Fake implements TransactionEntity {}

void main() {
  late MockSyncRepository mockSyncRepo;
  late MockTransactionRepository mockTxRepo;

  setUpAll(() {
    registerFallbackValue(FakeTransactionEntity());
  });

  setUp(() {
    mockSyncRepo = MockSyncRepository();
    mockTxRepo = MockTransactionRepository();
  });

  test('drains queue when entries exist and marks synced on success', () async {
    final queueEntry = SyncQueueEntry(
      localSequence: 1,
      entityId: 'tx-10',
      entityType: 'transaction',
      mutationType: MutationType.create,
      payload: '{"id":"tx-10","amount":1000.0}',
      lastKnownServerVersion: 0,
      createdAt: DateTime.now(),
    );

    final tx = TransactionEntity(
      id: 'tx-10',
      amount: 1000.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.pending,
      description: 'Pending Tx',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );

    var dequeueCount = 0;
    when(() => mockSyncRepo.dequeueNext()).thenAnswer((_) async {
      if (dequeueCount++ == 0) return Right(queueEntry);
      return const Right(null);
    });

    when(
      () => mockTxRepo.getTransactionById('tx-10'),
    ).thenAnswer((_) async => Right(tx));

    when(() => mockTxRepo.updateTransaction(any())).thenAnswer(
      (invocation) async =>
          Right(invocation.positionalArguments[0] as TransactionEntity),
    );

    when(
      () => mockSyncRepo.markSynced(1),
    ).thenAnswer((_) async => const Right(unit));

    final useCase = SyncPendingTransactionsUseCase(
      syncRepository: mockSyncRepo,
      transactionRepository: mockTxRepo,
      pushToRemote: (entry) async =>
          const SyncAttemptResult(entityId: 'tx-10', success: true),
    );

    final result = await useCase();

    expect(result.isRight(), true);
    verify(() => mockSyncRepo.markSynced(1)).called(1);
  });
}
