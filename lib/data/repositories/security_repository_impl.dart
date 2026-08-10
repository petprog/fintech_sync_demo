import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart' show sha256;
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/security_repository.dart';
import '../datasources/local/secure/secure_storage_datasource.dart';
import '../datasources/native/native_security_channel.dart';

@LazySingleton(as: SecurityRepository)
class SecurityRepositoryImpl implements SecurityRepository {
  final SecureStorageDatasource _secureStorage;
  final NativeSecurityChannel _nativeChannel;
  final LocalAuthentication _localAuth;

  SecurityRepositoryImpl(
    this._secureStorage,
    this._nativeChannel,
  ) : _localAuth = LocalAuthentication();

  @override
  Future<Either<Failure, Unit>> setPin(String pin) async {
    try {
      // Hash the PIN before storing — never store raw PINs.
      final hash = _hashPin(pin);
      await _secureStorage.savePinHash(hash);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to set PIN: $e'));
    }
  }

  @override
  Future<Either<Failure, bool>> verifyPin(String pin) async {
    try {
      final storedHash = await _secureStorage.getPinHash();
      if (storedHash == null) {
        return const Left(AuthFailure(message: 'No PIN set'));
      }
      final inputHash = _hashPin(pin);
      return Right(inputHash == storedHash);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to verify PIN: $e'));
    }
  }

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return canCheck && isDeviceSupported;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<Failure, bool>> authenticateBiometric() async {
    try {
      final result = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access your wallet',
      );
      return Right(result);
    } catch (e) {
      return Left(AuthFailure(message: 'Biometric auth failed: $e'));
    }
  }

  @override
  Future<Either<Failure, bool>> verifyCertificate(String host) async {
    try {
      final result = await _nativeChannel.verifyCertificate(host);
      return Right(result);
    } catch (e) {
      return Left(PlatformFailure(message: 'Cert verification failed: $e'));
    }
  }

  @override
  Future<bool> isPinSet() async {
    final hash = await _secureStorage.getPinHash();
    return hash != null && hash.isNotEmpty;
  }

  /// Simple SHA-256 hash for PIN.
  ///
  /// [Interview note — Security]:
  /// In production, use bcrypt or Argon2 with a salt for PIN hashing.
  /// SHA-256 is fast (bad for password hashing — enables brute force).
  /// A 6-digit PIN has only 1M combinations; bcrypt with cost=12 would
  /// make brute-forcing take ~12 days vs ~1 second with SHA-256.
  /// We use SHA-256 here to avoid adding a native bcrypt dependency.
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }
}
