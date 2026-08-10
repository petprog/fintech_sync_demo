import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintech_sync_demo/domain/entities/transaction_entity.dart';
import 'package:fintech_sync_demo/presentation/widgets/sync_status_chip.dart';

void main() {
  testWidgets('SyncStatusChip displays correct text and renders for pending status',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SyncStatusChip(status: SyncStatus.pending),
        ),
      ),
    );

    expect(find.text('PENDING'), findsOneWidget);
  });

  testWidgets('SyncStatusChip displays correct text for synced status',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SyncStatusChip(status: SyncStatus.synced),
        ),
      ),
    );

    expect(find.text('SYNCED'), findsOneWidget);
  });

  testWidgets('SyncStatusChip displays correct text for conflict status',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SyncStatusChip(status: SyncStatus.conflict),
        ),
      ),
    );

    expect(find.text('CONFLICT'), findsOneWidget);
  });
}
