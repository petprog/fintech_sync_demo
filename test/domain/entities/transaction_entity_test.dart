import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';

void main() {
  group('TransactionEntity', () {
    final now = DateTime(2026, 8, 9, 12, 0);
    final entity = TransactionEntity(
      id: 'tx-100',
      amount: 4500.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.completed,
      description: 'Grocery Shopping',
      note: 'Supermarket purchase',
      tags: const ['shopping', 'food'],
      counterparty: 'Shoprite',
      category: 'shopping',
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.synced,
      serverVersion: 1,
      walletId: 'wallet-001',
    );

    test('supports value equality', () {
      final copy = entity.copyWith();
      expect(entity, equals(copy));
    });

    test('copyWith updates properties correctly', () {
      final updated = entity.copyWith(
        syncStatus: SyncStatus.syncing,
        serverVersion: 2,
        note: 'Updated note',
      );

      expect(updated.syncStatus, SyncStatus.syncing);
      expect(updated.serverVersion, 2);
      expect(updated.note, 'Updated note');
      expect(updated.id, entity.id);
    });
  });
}
