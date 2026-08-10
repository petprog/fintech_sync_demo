import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/core/router/app_router.dart';
import 'package:fintech_sync_demo/domain/entities/user_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/auth_repository.dart';
import 'package:fintech_sync_demo/presentation/bloc/auth/auth_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthRepository mockAuthRepo;
  late AuthBloc authBloc;
  late AppRouter appRouter;

  setUp(() {
    mockAuthRepo = MockAuthRepository();
    when(() => mockAuthRepo.getCurrentUser()).thenAnswer((_) async => null);
    when(
      () => mockAuthRepo.watchAuthState(),
    ).thenAnswer((_) => const Stream.empty());

    authBloc = AuthBloc(mockAuthRepo);
    appRouter = AppRouter(authBloc: authBloc);
  });

  tearDown(() {
    authBloc.close();
  });

  testWidgets(
    'Deep link while logged out redirects to /login and resumes post-auth',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: appRouter.router),
      );

      // Initial state: unauthenticated, redirected to login page
      await tester.pumpAndSettle();
      expect(find.text('Sign In'), findsWidgets);

      // Simulate deep link navigation while logged out
      appRouter.router.go('/transaction/tx-999');
      await tester.pumpAndSettle();

      // Guard should keep user on /login since not authenticated
      expect(find.text('Sign In'), findsWidgets);

      // Simulate successful authentication
      const user = UserEntity(
        id: 'user-777',
        email: 'user@test.com',
        displayName: 'Authenticated User',
        authProvider: AuthProvider.email,
      );

      when(
        () => mockAuthRepo.signInWithEmail(any(), any()),
      ).thenAnswer((_) async => const Right(user));

      authBloc.add(
        const AuthSignInWithEmailRequested('user@test.com', 'pass123'),
      );
      await tester.pumpAndSettle();

      // Force router refresh on auth state change
      appRouter.router.refresh();
      await tester.pumpAndSettle();

      // After auth, router should resume pending deep link -> /transaction/tx-999
      expect(find.textContaining('Transaction tx-999'), findsOneWidget);
    },
  );
}
