import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dartz/dartz.dart';

import 'package:fintech_sync_demo/core/error/failures.dart';
import 'package:fintech_sync_demo/domain/entities/user_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/auth_repository.dart';
import 'package:fintech_sync_demo/presentation/bloc/auth/auth_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository mockAuthRepository;
  late AuthBloc authBloc;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    authBloc = AuthBloc(mockAuthRepository);
  });

  tearDown(() {
    authBloc.close();
  });

  const testUser = UserEntity(
    id: 'user-123',
    email: 'test@example.com',
    displayName: 'Test User',
    authProvider: AuthProvider.email,
  );

  group('AuthBloc', () {
    test('initial state is AuthInitial', () {
      expect(authBloc.state, isA<AuthInitial>());
    });

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthAuthenticated] on successful email sign-in',
      build: () {
        when(() => mockAuthRepository.signInWithEmail(any(), any()))
            .thenAnswer((_) async => const Right(testUser));
        return authBloc;
      },
      act: (bloc) =>
          bloc.add(const AuthSignInWithEmailRequested('test@example.com', 'password')),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthAuthenticated>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] on failed sign-in',
      build: () {
        when(() => mockAuthRepository.signInWithEmail(any(), any()))
            .thenAnswer((_) async => const Left(
                  AuthFailure(message: 'Invalid credentials'),
                ));
        return authBloc;
      },
      act: (bloc) =>
          bloc.add(const AuthSignInWithEmailRequested('test@example.com', 'wrong')),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthUnauthenticated] on sign out',
      build: () {
        when(() => mockAuthRepository.signOut())
            .thenAnswer((_) async => const Right(unit));
        return authBloc;
      },
      act: (bloc) => bloc.add(AuthSignOutRequested()),
      expect: () => [
        isA<AuthUnauthenticated>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthAuthenticated] when user is already logged in',
      build: () {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);
        return authBloc;
      },
      act: (bloc) => bloc.add(AuthCheckRequested()),
      expect: () => [
        isA<AuthAuthenticated>(),
      ],
    );
  });
}
