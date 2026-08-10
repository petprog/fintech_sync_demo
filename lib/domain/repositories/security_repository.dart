import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';

/// Repository contract for security features (PIN, biometrics, cert pinning).
abstract class SecurityRepository {
  /// Store a hashed PIN in secure storage.
  Future<Either<Failure, Unit>> setPin(String pin);

  /// Verify a PIN against the stored hash.
  Future<Either<Failure, bool>> verifyPin(String pin);

  /// Check if the device supports biometric authentication.
  Future<bool> isBiometricAvailable();

  /// Prompt biometric authentication (Face ID / Touch ID / fingerprint).
  Future<Either<Failure, bool>> authenticateBiometric();

  /// Verify a server's SSL certificate via native platform channel.
  ///
  /// [Interview note]: This calls into Swift (iOS) or Kotlin (Android) code
  /// that performs SPKI-based certificate pinning at the TLS layer.
  /// See: ios/Runner/CertPinning.swift, android/.../CertPinning.kt
  Future<Either<Failure, bool>> verifyCertificate(String host);

  /// Check if a PIN has been set up.
  Future<bool> isPinSet();
}
