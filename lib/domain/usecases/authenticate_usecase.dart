import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// Use case: Authenticate the user.
class AuthenticateUseCase {
  final AuthRepository _repository;

  AuthenticateUseCase(this._repository);

  Future<Either<Failure, UserEntity>> signInWithEmail(
    String email,
    String password,
  ) {
    return _repository.signInWithEmail(email, password);
  }

  Future<Either<Failure, UserEntity>> signInWithGoogle() {
    return _repository.signInWithGoogle();
  }

  Future<Either<Failure, UserEntity>> signInAnonymously() {
    return _repository.signInAnonymously();
  }

  Future<Either<Failure, Unit>> signOut() {
    return _repository.signOut();
  }
}
