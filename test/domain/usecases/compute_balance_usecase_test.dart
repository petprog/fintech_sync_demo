import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/data/models/transaction_model.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/usecases/compute_balance_usecase.dart';

void main() {
  late ComputeBalanceUseCase useCase;

  setUp(() {
    useCase = ComputeBalanceUseCase();
  });

  final transactions = [
    TransactionModel.fromEntity(
      TransactionEntity(
        id: 'tx-1',
        amount: 10000.0,
        currency: 'NGN',
        type: TransactionType.credit,
        status: TransactionStatus.completed,
        description: 'Credit Tx',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ).toJson(),
    TransactionModel.fromEntity(
      TransactionEntity(
        id: 'tx-2',
        amount: 2500.0,
        currency: 'NGN',
        type: TransactionType.debit,
        status: TransactionStatus.completed,
        description: 'Debit Tx',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ).toJson(),
    TransactionModel.fromEntity(
      TransactionEntity(
        id: 'tx-3',
        amount: 5000.0,
        currency: 'NGN',
        type: TransactionType.credit,
        status: TransactionStatus.pending,
        description: 'Pending Credit Tx',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ).toJson(),
  ];

  test(
    'call computes net balance correctly on main thread (useIsolate: false)',
    () async {
      final balance = await useCase(transactions, useIsolate: false);
      // 10000 (credit) - 2500 (debit) = 7500.0
      expect(balance, 7500.0);
    },
  );

  test(
    'call computes net balance correctly using Isolate (useIsolate: true)',
    () async {
      final balance = await useCase(transactions, useIsolate: true);
      expect(balance, 7500.0);
    },
  );
}
