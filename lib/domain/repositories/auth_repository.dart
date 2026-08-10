import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/user_entity.dart';

/// Repository contract for authentication.
abstract class AuthRepository {
  /// Sign in with email and password.
  Future<Either<Failure, UserEntity>> signInWithEmail(
    String email,
    String password,
  );

  /// Sign in with Google.
  Future<Either<Failure, UserEntity>> signInWithGoogle();

  /// Sign in anonymously (guest mode).
  Future<Either<Failure, UserEntity>> signInAnonymously();

  /// Upgrade an anonymous account to a full account.
  Future<Either<Failure, UserEntity>> upgradeAnonymousAccount(
    String email,
    String password,
  );

  /// Sign out and clear tokens.
  Future<Either<Failure, Unit>> signOut();

  /// Watch the authentication state as a reactive stream.
  Stream<UserEntity?> watchAuthState();

  /// Get the current user (null if not authenticated).
  Future<UserEntity?> getCurrentUser();

  /// Refresh the access token.
  Future<Either<Failure, String>> refreshToken();
}
