import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/transaction_repository.dart';
import 'package:fintech_sync_demo/presentation/bloc/transactions/transactions_bloc.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockTransactionRepository mockTxRepo;

  setUp(() {
    mockTxRepo = MockTransactionRepository();
  });

  final testTxs = [
    TransactionEntity(
      id: 'tx-100',
      amount: 2500.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.completed,
      description: 'Supermarket',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ];

  group('TransactionsBloc', () {
    test('initial state has empty transactions and non-loading status', () {
      final bloc = TransactionsBloc(mockTxRepo);
      expect(bloc.state.transactions, isEmpty);
      expect(bloc.state.isLoading, false);
      bloc.close();
    });

    blocTest<TransactionsBloc, TransactionsState>(
      'emits updated state when TransactionsLoadRequested succeeds',
      build: () {
        when(
          () => mockTxRepo.getTransactions(
            cursor: any(named: 'cursor'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => Right(testTxs));
        when(
          () => mockTxRepo.watchTransactions(),
        ).thenAnswer((_) => Stream.value(testTxs));
        return TransactionsBloc(mockTxRepo);
      },
      act: (bloc) => bloc.add(TransactionsLoadRequested()),
      expect: () => [
        const TransactionsState(isLoading: true),
        TransactionsState(
          isLoading: false,
          transactions: testTxs,
          hasReachedEnd: true,
          lastCursor: 'tx-100',
        ),
      ],
    );
  });
}
