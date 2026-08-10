import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintech_sync_demo/presentation/widgets/conflict_resolution_dialog.dart';

void main() {
  testWidgets(
    'ConflictResolutionDialog renders side-by-side values and responds to Keep Mine',
    (WidgetTester tester) async {
      String? chosenResolution;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ConflictResolutionDialog(
              entityId: 'tx-conflict-1',
              localData: const {'amount': '1500.0', 'note': 'Local note'},
              serverData: const {'amount': '2000.0', 'note': 'Server note'},
              conflictingFields: const ['amount'],
              onResolved: (resolution) {
                chosenResolution = resolution;
              },
            ),
          ),
        ),
      );

      expect(find.text('Sync Conflict'), findsOneWidget);
      expect(find.text('1500.0'), findsOneWidget);
      expect(find.text('2000.0'), findsOneWidget);
      expect(find.text('Keep Mine'), findsOneWidget);
      expect(find.text('Accept Server'), findsOneWidget);

      await tester.tap(find.text('Keep Mine'));
      await tester.pumpAndSettle();

      expect(chosenResolution, 'local');
    },
  );

  testWidgets('ConflictResolutionDialog responds to Accept Server', (
    WidgetTester tester,
  ) async {
    String? chosenResolution;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConflictResolutionDialog(
            entityId: 'tx-conflict-1',
            localData: const {'amount': '1500.0'},
            serverData: const {'amount': '2000.0'},
            conflictingFields: const ['amount'],
            onResolved: (resolution) {
              chosenResolution = resolution;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Accept Server'));
    await tester.pumpAndSettle();

    expect(chosenResolution, 'server');
  });
}
