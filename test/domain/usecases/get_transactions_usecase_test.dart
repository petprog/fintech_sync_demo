import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/transaction_repository.dart';
import 'package:fintech_sync_demo/domain/usecases/get_transactions_usecase.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockTransactionRepository mockRepository;
  late GetTransactionsUseCase useCase;

  setUp(() {
    mockRepository = MockTransactionRepository();
    useCase = GetTransactionsUseCase(mockRepository);
  });

  final testTransactions = [
    TransactionEntity(
      id: 'tx-1',
      amount: 500.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.completed,
      description: 'Test Tx 1',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ];

  test('calls repository getTransactions with cursor and limit', () async {
    when(
      () => mockRepository.getTransactions(cursor: 'tx-0', limit: 30),
    ).thenAnswer((_) async => Right(testTransactions));

    final result = await useCase(cursor: 'tx-0', limit: 30);

    expect(result, Right(testTransactions));
    verify(
      () => mockRepository.getTransactions(cursor: 'tx-0', limit: 30),
    ).called(1);
  });
}
