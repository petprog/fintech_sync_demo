import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/data/models/wallet_model.dart';

void main() {
  group('WalletModel', () {
    final now = DateTime(2026, 8, 9, 12, 0);
    final model = WalletModel(
      id: 'wallet-1',
      balance: 150000.0,
      currency: 'NGN',
      userId: 'usr-1',
      lastUpdated: now,
    );

    test('toEntity converts WalletModel to WalletEntity', () {
      final entity = model.toEntity();
      expect(entity.id, 'wallet-1');
      expect(entity.balance, 150000.0);
      expect(entity.currency, 'NGN');
      expect(entity.userId, 'usr-1');
    });

    test('fromEntity converts WalletEntity to WalletModel', () {
      final entity = model.toEntity();
      final converted = WalletModel.fromEntity(entity);
      expect(converted.id, model.id);
      expect(converted.balance, model.balance);
    });

    test('fromJson and toJson serialization', () {
      final jsonMap = {
        'id': 'wallet-2',
        'balance': 50000.0,
        'currency': 'NGN',
        'user_id': 'usr-2',
        'last_updated': now.toIso8601String(),
      };

      final parsed = WalletModel.fromJson(jsonMap);
      expect(parsed.id, 'wallet-2');
      expect(parsed.balance, 50000.0);

      final outputJson = parsed.toJson();
      expect(outputJson['id'], 'wallet-2');
      expect(outputJson['user_id'], 'usr-2');
    });
  });
}
