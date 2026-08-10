import 'package:flutter_test/flutter_test.dart';

import 'package:fintech_sync_demo/domain/entities/conflict_result.dart';
import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/domain/usecases/resolve_conflict_usecase.dart';

/// Unit tests for the conflict resolution use case.
///
/// ╔══════════════════════════════════════════════════════════════════════════╗
/// ║  THE MOST INTERVIEW-CRITICAL TEST FILE                                ║
/// ║                                                                        ║
/// ║  Interviewers will drill into:                                        ║
/// ║  1. How do you test two competing resolution strategies?              ║
/// ║  2. What edge cases did you consider?                                 ║
/// ║  3. How does the field-level merge handle empty/null values?          ║
/// ║  4. What happens when timestamps are identical?                       ║
/// ╚══════════════════════════════════════════════════════════════════════════╝
void main() {
  late ResolveConflictUseCase useCase;
  late TransactionEntity baseTransaction;

  setUp(() {
    useCase = ResolveConflictUseCase();

    // Base transaction that both local and server versions diverge from
    baseTransaction = TransactionEntity(
      id: 'tx-001',
      amount: 1000.0,
      currency: 'NGN',
      type: TransactionType.debit,
      status: TransactionStatus.pending,
      description: 'Test payment',
      note: 'Original note',
      tags: ['food'],
      counterparty: 'Shop A',
      category: 'shopping',
      createdAt: DateTime(2026, 1, 1, 12, 0),
      updatedAt: DateTime(2026, 1, 1, 12, 0),
      syncStatus: SyncStatus.conflict,
      serverVersion: 1,
    );
  });

  group('Last-Write-Wins (LWW) Strategy', () {
    test('server wins when server timestamp is newer', () {
      final local = baseTransaction.copyWith(
        note: 'Local edit',
        updatedAt: DateTime(2026, 1, 1, 12, 0), // older
      );
      final server = baseTransaction.copyWith(
        note: 'Server edit',
        updatedAt: DateTime(2026, 1, 1, 12, 5), // newer (5 min later)
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.lastWriteWins,
      );

      expect(result.isRight(), true);
      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictResolved>());
          final resolved = conflictResult as ConflictResolved;
          expect(resolved.mergedTransaction.note, 'Server edit');
          expect(resolved.strategyUsed, contains('server'));
        },
      );
    });

    test('client wins when client timestamp is newer', () {
      final local = baseTransaction.copyWith(
        note: 'Local edit',
        updatedAt: DateTime(2026, 1, 1, 12, 10), // newer
      );
      final server = baseTransaction.copyWith(
        note: 'Server edit',
        updatedAt: DateTime(2026, 1, 1, 12, 5), // older
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.lastWriteWins,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          expect(resolved.mergedTransaction.note, 'Local edit');
          expect(resolved.strategyUsed, contains('client'));
        },
      );
    });

    test('server wins when timestamps are equal (fintech convention)', () {
      final timestamp = DateTime(2026, 1, 1, 12, 0);
      final local = baseTransaction.copyWith(
        note: 'Local edit',
        updatedAt: timestamp,
      );
      final server = baseTransaction.copyWith(
        note: 'Server edit',
        updatedAt: timestamp,
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.lastWriteWins,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          // Server wins on tie because in fintech, server state
          // (from payment processor webhooks) is authoritative
          expect(resolved.mergedTransaction.note, 'Server edit');
          expect(resolved.strategyUsed, contains('server'));
        },
      );
    });

    test('resolved transaction has synced status and updated server version', () {
      final local = baseTransaction.copyWith(
        updatedAt: DateTime(2026, 1, 1, 12, 0),
      );
      final server = baseTransaction.copyWith(
        updatedAt: DateTime(2026, 1, 1, 12, 5),
        serverVersion: 3,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.lastWriteWins,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          expect(resolved.mergedTransaction.syncStatus, SyncStatus.synced);
          expect(resolved.mergedTransaction.serverVersion, 3);
        },
      );
    });
  });

  group('Field-Level Merge Strategy', () {
    test('auto-merges when only safe fields differ', () {
      final local = baseTransaction.copyWith(
        note: 'Updated by user offline',
        tags: ['food', 'personal'],
        // amount and status are SAME as server → no dangerous conflict
      );
      final server = baseTransaction.copyWith(
        note: 'Original note', // different from local
        tags: ['food', 'business'], // different from local
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictResolved>());
          final resolved = conflictResult as ConflictResolved;

          // Note: client's note wins (user intended this change)
          expect(resolved.mergedTransaction.note, 'Updated by user offline');

          // Tags: union of both (additive merge)
          expect(
            resolved.mergedTransaction.tags,
            containsAll(['food', 'personal', 'business']),
          );

          expect(resolved.strategyUsed, contains('field-level-merge'));
        },
      );
    });

    test('requires manual resolution when amount differs', () {
      final local = baseTransaction.copyWith(
        amount: 1500.0, // User changed amount offline
        note: 'Updated note',
      );
      final server = baseTransaction.copyWith(
        amount: 2000.0, // Server changed amount (webhook)
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictRequiresManualResolution>());
          final manual = conflictResult as ConflictRequiresManualResolution;
          expect(manual.conflictingFields, contains('amount'));
          expect(manual.localVersion.amount, 1500.0);
          expect(manual.serverVersion.amount, 2000.0);
        },
      );
    });

    test('requires manual resolution when status differs', () {
      final local = baseTransaction.copyWith(
        status: TransactionStatus.pending, // User still sees pending
      );
      final server = baseTransaction.copyWith(
        status: TransactionStatus.completed, // Webhook marked completed
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictRequiresManualResolution>());
          final manual = conflictResult as ConflictRequiresManualResolution;
          expect(manual.conflictingFields, contains('status'));
        },
      );
    });

    test('requires manual resolution when both amount AND status differ', () {
      final local = baseTransaction.copyWith(
        amount: 1500.0,
        status: TransactionStatus.failed,
      );
      final server = baseTransaction.copyWith(
        amount: 2000.0,
        status: TransactionStatus.completed,
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictRequiresManualResolution>());
          final manual = conflictResult as ConflictRequiresManualResolution;
          expect(manual.conflictingFields, hasLength(2));
          expect(manual.conflictingFields, containsAll(['amount', 'status']));
        },
      );
    });

    test('auto-resolves when amount and status are same, only note differs', () {
      final local = baseTransaction.copyWith(
        note: 'My personal note',
        amount: 1000.0, // same
        status: TransactionStatus.pending, // same
      );
      final server = baseTransaction.copyWith(
        note: 'Server note',
        amount: 1000.0, // same
        status: TransactionStatus.pending, // same
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictResolved>());
          final resolved = conflictResult as ConflictResolved;
          // Client's note wins (user intended this change)
          expect(resolved.mergedTransaction.note, 'My personal note');
        },
      );
    });

    test('handles empty note from client gracefully', () {
      final local = baseTransaction.copyWith(
        note: '', // User cleared the note
      );
      final server = baseTransaction.copyWith(
        note: 'Server note',
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          // Empty note from client doesn't override server (only non-empty wins)
          expect(resolved.mergedTransaction.note, 'Server note');
        },
      );
    });

    test('tags merge is additive (union, no duplicates)', () {
      final local = baseTransaction.copyWith(
        tags: ['food', 'urgent', 'personal'],
      );
      final server = baseTransaction.copyWith(
        tags: ['food', 'business', 'reviewed'],
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          final mergedTags = resolved.mergedTransaction.tags;
          // Union of both tag sets, no duplicates
          expect(mergedTags, containsAll(['food', 'urgent', 'personal', 'business', 'reviewed']));
          // 'food' should appear only once
          expect(mergedTags.where((t) => t == 'food').length, 1);
        },
      );
    });
  });

  group('Edge Cases', () {
    test('identical transactions produce resolved result', () {
      final result = useCase(
        localVersion: baseTransaction,
        serverVersion: baseTransaction.copyWith(serverVersion: 2),
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          expect(conflictResult, isA<ConflictResolved>());
        },
      );
    });

    test('category change auto-merges (safe field)', () {
      final local = baseTransaction.copyWith(category: 'food');
      final server = baseTransaction.copyWith(
        category: 'shopping',
        serverVersion: 2,
      );

      final result = useCase(
        localVersion: local,
        serverVersion: server,
        strategy: ConflictStrategy.fieldLevelMerge,
      );

      result.fold(
        (failure) => fail('Should not fail'),
        (conflictResult) {
          final resolved = conflictResult as ConflictResolved;
          expect(resolved.mergedTransaction.category, 'food'); // client wins
        },
      );
    });
  });
}
