import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';

/// Secure storage datasource for sensitive data (Tier 1).
///
/// [Interview note — Why Secure Storage for tokens/PIN?]:
/// - On iOS: Uses the Keychain, which is encrypted by the Secure Enclave
///   and persists across app reinstalls (unless explicitly deleted).
/// - On Android: Uses the AndroidKeystore system. Data is encrypted with
///   a hardware-backed key on devices that support it.
///
/// Why NOT Hive for tokens?
/// - Hive stores data as plaintext files on disk. A rooted/jailbroken
///   device can read them trivially.
/// - Hive's encryption box uses AES, but you still need to store the
///   encryption key somewhere — which brings you back to Secure Storage.
///
/// Why NOT Drift for tokens?
/// - SQLite databases are plaintext files. Even with SQLCipher (encrypted
///   SQLite), you need to store the encryption passphrase in Secure Storage.
/// - Over-engineering: tokens are key-value pairs, not relational data.
@lazySingleton
class SecureStorageDatasource {
  final FlutterSecureStorage _storage;

  SecureStorageDatasource()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        );

  // ─── Access Token ───────────────────────────────────────────────────
  Future<String?> getAccessToken() =>
      _storage.read(key: StorageKeys.accessToken);

  Future<void> saveAccessToken(String token) =>
      _storage.write(key: StorageKeys.accessToken, value: token);

  Future<void> deleteAccessToken() =>
      _storage.delete(key: StorageKeys.accessToken);

  // ─── Refresh Token ──────────────────────────────────────────────────
  Future<String?> getRefreshToken() =>
      _storage.read(key: StorageKeys.refreshToken);

  Future<void> saveRefreshToken(String token) =>
      _storage.write(key: StorageKeys.refreshToken, value: token);

  Future<void> deleteRefreshToken() =>
      _storage.delete(key: StorageKeys.refreshToken);

  // ─── PIN ────────────────────────────────────────────────────────────
  /// Store a PIN hash (NOT the raw PIN).
  ///
  /// [Interview note — Security]:
  /// We store a hash of the PIN, not the PIN itself. Even if an attacker
  /// extracts data from the Keychain, they get a hash, not the PIN.
  /// In production, use bcrypt or Argon2 for hashing. For this demo,
  /// we use a simple hash to keep dependencies minimal.
  Future<void> savePinHash(String pinHash) =>
      _storage.write(key: StorageKeys.pinHash, value: pinHash);

  Future<String?> getPinHash() =>
      _storage.read(key: StorageKeys.pinHash);

  Future<void> deletePinHash() =>
      _storage.delete(key: StorageKeys.pinHash);

  // ─── User ID ────────────────────────────────────────────────────────
  Future<void> saveUserId(String userId) =>
      _storage.write(key: StorageKeys.userId, value: userId);

  Future<String?> getUserId() =>
      _storage.read(key: StorageKeys.userId);

  // ─── Clear All ──────────────────────────────────────────────────────
  Future<void> clearAll() => _storage.deleteAll();
}
