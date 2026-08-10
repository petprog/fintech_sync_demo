import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local/secure/secure_storage_datasource.dart';
import '../datasources/remote/mock/mock_auth_datasource.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final MockAuthDatasource _authDatasource;
  final SecureStorageDatasource _secureStorage;

  AuthRepositoryImpl(
    @Named('mock') this._authDatasource,
    this._secureStorage,
  );

  @override
  Future<Either<Failure, UserEntity>> signInWithEmail(
      String email, String password) async {
    try {
      final user = await _authDatasource.signInWithEmail(email, password);
      await _secureStorage.saveUserId(user.id);
      await _secureStorage.saveAccessToken(
          'mock_token_${DateTime.now().millisecondsSinceEpoch}');
      await _secureStorage.saveRefreshToken(
          'mock_refresh_${DateTime.now().millisecondsSinceEpoch}');
      return Right(user.toEntity());
    } catch (e) {
      return Left(AuthFailure(message: 'Sign in failed: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    try {
      final user = await _authDatasource.signInWithGoogle();
      await _secureStorage.saveUserId(user.id);
      await _secureStorage.saveAccessToken(
          'mock_token_${DateTime.now().millisecondsSinceEpoch}');
      return Right(user.toEntity());
    } catch (e) {
      return Left(AuthFailure(message: 'Google sign in failed: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInAnonymously() async {
    try {
      final user = await _authDatasource.signInAnonymously();
      await _secureStorage.saveUserId(user.id);
      return Right(user.toEntity());
    } catch (e) {
      return Left(AuthFailure(message: 'Anonymous sign in failed: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> upgradeAnonymousAccount(
      String email, String password) async {
    try {
      final user = await _authDatasource.upgradeAnonymous(email, password);
      return Right(user.toEntity());
    } catch (e) {
      return Left(AuthFailure(message: 'Account upgrade failed: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    try {
      await _authDatasource.signOut();
      await _secureStorage.clearAll();
      return const Right(unit);
    } catch (e) {
      return Left(AuthFailure(message: 'Sign out failed: $e'));
    }
  }

  @override
  Stream<UserEntity?> watchAuthState() {
    return _authDatasource
        .watchAuthState()
        .map((user) => user?.toEntity());
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final user = _authDatasource.getCurrentUser();
    return user?.toEntity();
  }

  @override
  Future<Either<Failure, String>> refreshToken() async {
    try {
      final token = await _authDatasource.refreshToken();
      await _secureStorage.saveAccessToken(token);
      return Right(token);
    } catch (e) {
      return Left(AuthFailure(message: 'Token refresh failed: $e'));
    }
  }
}
