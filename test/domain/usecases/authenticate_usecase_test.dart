import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/domain/entities/user_entity.dart';
import 'package:fintech_sync_demo/domain/repositories/auth_repository.dart';
import 'package:fintech_sync_demo/domain/usecases/authenticate_usecase.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository mockAuthRepo;
  late AuthenticateUseCase useCase;

  setUp(() {
    mockAuthRepo = MockAuthRepository();
    useCase = AuthenticateUseCase(mockAuthRepo);
  });

  const testUser = UserEntity(
    id: 'user-001',
    email: 'user@test.com',
    displayName: 'Test User',
    authProvider: AuthProvider.email,
  );

  test('signInWithEmail delegates to auth repository', () async {
    when(
      () => mockAuthRepo.signInWithEmail('user@test.com', 'pass123'),
    ).thenAnswer((_) async => const Right(testUser));

    final result = await useCase.signInWithEmail('user@test.com', 'pass123');

    expect(result, const Right(testUser));
    verify(
      () => mockAuthRepo.signInWithEmail('user@test.com', 'pass123'),
    ).called(1);
  });

  test('signInWithGoogle delegates to auth repository', () async {
    when(
      () => mockAuthRepo.signInWithGoogle(),
    ).thenAnswer((_) async => const Right(testUser));

    final result = await useCase.signInWithGoogle();

    expect(result, const Right(testUser));
    verify(() => mockAuthRepo.signInWithGoogle()).called(1);
  });

  test('signInAnonymously delegates to auth repository', () async {
    const guestUser = UserEntity(
      id: 'guest-1',
      authProvider: AuthProvider.anonymous,
      isAnonymous: true,
    );

    when(
      () => mockAuthRepo.signInAnonymously(),
    ).thenAnswer((_) async => const Right(guestUser));

    final result = await useCase.signInAnonymously();

    expect(result, const Right(guestUser));
    verify(() => mockAuthRepo.signInAnonymously()).called(1);
  });
}
