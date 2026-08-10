import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fintech_sync_demo/domain/entities/conflict_result.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/usecases/resolve_conflict_usecase.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Integration: Conflict resolution engine handles field-level conflict escalation',
    (WidgetTester tester) async {
      final useCase = ResolveConflictUseCase();
      final now = DateTime.now();

      final localTx = TransactionEntity(
        id: 'tx-conflict-integ',
        amount: 15000.0,
        currency: 'NGN',
        type: TransactionType.debit,
        status: TransactionStatus.pending,
        description: 'Local Edit',
        note: 'User note',
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.conflict,
      );

      final serverTx = localTx.copyWith(
        amount: 20000.0, // Amount conflict -> requires manual resolution
        note: 'Server note',
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: localTx,
        serverVersion: serverTx,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      expect(result.isRight(), true);
      result.fold((failure) => fail('Should not fail'), (conflictResult) {
        // Must escalate to manual resolution because amount differs
        switch (conflictResult) {
          case ConflictResolved():
            fail('Should require manual resolution');
          case ConflictRequiresManualResolution(
            localVersion: final local,
            serverVersion: final server,
            conflictingFields: final fields,
          ):
            expect(fields, contains('amount'));
            expect(local.amount, 15000.0);
            expect(server.amount, 20000.0);
        }
      });
    },
  );
}
