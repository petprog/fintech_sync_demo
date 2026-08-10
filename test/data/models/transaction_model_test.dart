import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/data/models/transaction_model.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';

void main() {
  group('TransactionModel', () {
    final now = DateTime(2026, 8, 9, 12, 0);

    final model = TransactionModel(
      id: 'tx-200',
      amount: 10000.0,
      currency: 'NGN',
      type: 'credit',
      status: 'completed',
      description: 'Salary Payout',
      note: 'August salary',
      tags: const ['work', 'salary'],
      counterparty: 'Acme Corp',
      category: 'salary',
      createdAt: now,
      updatedAt: now,
      syncStatus: 'synced',
      serverVersion: 5,
      walletId: 'w-1',
    );

    test('toEntity converts Model to Entity accurately', () {
      final entity = model.toEntity();

      expect(entity.id, 'tx-200');
      expect(entity.amount, 10000.0);
      expect(entity.type, TransactionType.credit);
      expect(entity.status, TransactionStatus.completed);
      expect(entity.syncStatus, SyncStatus.synced);
      expect(entity.serverVersion, 5);
      expect(entity.tags, ['work', 'salary']);
    });

    test('fromEntity converts Entity to Model accurately', () {
      final entity = model.toEntity();
      final convertedModel = TransactionModel.fromEntity(entity);

      expect(convertedModel.id, model.id);
      expect(convertedModel.amount, model.amount);
      expect(convertedModel.type, 'credit');
      expect(convertedModel.status, 'completed');
      expect(convertedModel.syncStatus, 'synced');
    });

    test('fromJson and toJson serialization', () {
      final jsonMap = {
        'id': 'tx-300',
        'amount': 2500.0,
        'currency': 'NGN',
        'type': 'debit',
        'status': 'pending',
        'description': 'Uber Ride',
        'note': '',
        'tags': <String>[],
        'counterparty': 'Uber',
        'category': 'transport',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'sync_status': 'pending',
        'server_version': 1,
        'wallet_id': null,
      };

      final parsed = TransactionModel.fromJson(jsonMap);
      expect(parsed.id, 'tx-300');
      expect(parsed.amount, 2500.0);
      expect(parsed.description, 'Uber Ride');

      final outputJson = parsed.toJson();
      expect(outputJson['id'], 'tx-300');
      expect(outputJson['amount'], 2500.0);
      expect(outputJson['type'], 'debit');
    });
  });
}
