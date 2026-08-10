import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/presentation/widgets/transaction_row.dart';

void main() {
  final now = DateTime.now();
  final creditTx = TransactionEntity(
    id: 'tx-credit-1',
    amount: 15000.0,
    currency: 'NGN',
    type: TransactionType.credit,
    status: TransactionStatus.completed,
    description: 'Salary Payment',
    counterparty: 'Acme Corp',
    category: 'salary',
    createdAt: now,
    updatedAt: now,
    syncStatus: SyncStatus.synced,
  );

  final debitTx = TransactionEntity(
    id: 'tx-debit-1',
    amount: 3200.0,
    currency: 'NGN',
    type: TransactionType.debit,
    status: TransactionStatus.completed,
    description: 'Dinner at Restaurant',
    counterparty: 'KFC',
    category: 'food',
    createdAt: now,
    updatedAt: now,
    syncStatus: SyncStatus.pending,
  );

  testWidgets(
    'TransactionRow renders credit transaction with positive amount prefix',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TransactionRow(transaction: creditTx)),
        ),
      );

      expect(find.text('Salary Payment'), findsOneWidget);
      expect(find.text('Acme Corp'), findsOneWidget);
      expect(find.text('+₦15000.00'), findsOneWidget);
      expect(find.text('SYNCED'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionRow renders debit transaction with negative amount prefix',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TransactionRow(transaction: debitTx)),
        ),
      );

      expect(find.text('Dinner at Restaurant'), findsOneWidget);
      expect(find.text('KFC'), findsOneWidget);
      expect(find.text('-₦3200.00'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
    },
  );

  testWidgets('TransactionRow invokes onTap callback when pressed', (
    WidgetTester tester,
  ) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionRow(
            transaction: creditTx,
            onTap: () {
              tapped = true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Salary Payment'));
    expect(tapped, true);
  });
}
