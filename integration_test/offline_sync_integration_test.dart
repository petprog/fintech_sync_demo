import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fintech_sync_demo/data/datasources/local/drift/app_database.dart';
import 'package:fintech_sync_demo/data/repositories/transaction_repository_impl.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late TransactionRepositoryImpl repo;

  setUp(() {
    // In-memory database for integration testing
    database = AppDatabase();
    repo = TransactionRepositoryImpl(database);
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets(
    'Integration: Offline transaction creation writes to Drift DB & Sync Queue atomically',
    (WidgetTester tester) async {
      final now = DateTime.now();
      final newTx = TransactionEntity(
        id: 'tx-integration-1',
        amount: 8500.0,
        currency: 'NGN',
        type: TransactionType.debit,
        status: TransactionStatus.pending,
        description: 'Electricity Bill',
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
      );

      // 1. Create transaction via repository
      final result = await repo.createTransaction(newTx);
      expect(result.isRight(), true);

      // 2. Query Drift DB directly to verify Outbox pattern write
      final dbTx = await database.getTransactionById('tx-integration-1');
      expect(dbTx, isNotNull);
      expect(dbTx!.amount, 8500.0);
      expect(dbTx.syncStatus, 'pending');

      // 3. Verify sync queue entry was written atomically in the same transaction
      final depth = await database.getSyncQueueDepth();
      expect(depth, 1);

      final queueEntry = await database.getNextSyncEntry();
      expect(queueEntry, isNotNull);
      expect(queueEntry!.entityId, 'tx-integration-1');
      expect(queueEntry.mutationType, 'create');
    },
  );
}
