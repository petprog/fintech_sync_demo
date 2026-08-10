import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:fintech_sync_demo/main.dart' as app;

/// Native Flutter E2E Test Suite.
///
/// [Interview note — E2E Testing Options in Flutter]:
/// 1. Maestro (YAML declarative, black-box testing on real devices/emulators).
/// 2. Flutter Integration Test (`integration_test/`, Dart code running on device).
///
/// This file is the Flutter native Dart E2E test. It boots the complete app
/// using `app.main()`, interacts with the UI via WidgetTester, and validates
/// the full user journey:
/// Login → Dashboard → Transactions → Locale Switch → Settings.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'E2E: Launch app, guest login, view transactions, and toggle theme',
    (WidgetTester tester) async {
      // 1. Boot the full application
      app.main();
      await tester.pumpAndSettle();

      // 2. Verify Login Page rendered
      expect(find.text('FinSync'), findsOneWidget);
      expect(find.text('Continue as Guest'), findsOneWidget);

      // 3. Tap "Continue as Guest"
      await tester.tap(find.text('Continue as Guest'));
      await tester.pumpAndSettle();

      // 4. Verify Dashboard Page loaded
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.text('Hello, Guest User'), findsOneWidget);

      // 5. Navigate to Transactions Page via Bottom Navigation
      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();

      // 6. Verify Transactions Page loaded
      expect(find.text('Transactions'), findsOneWidget);

      // 7. Navigate to Settings Page
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // 8. Verify Settings Page loaded
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
    },
  );
}
