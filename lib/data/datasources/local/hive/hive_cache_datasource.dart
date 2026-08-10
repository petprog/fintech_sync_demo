import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';

/// Hive-based key-value cache for non-sensitive preferences (Tier 3).
///
/// [Interview note — Why Hive for preferences?]:
/// - No schema overhead (unlike Drift, which requires table definitions).
/// - Very fast reads (~µs) since data is memory-mapped.
/// - Perfect for simple key-value pairs: locale, theme, feature flags.
///
/// Why NOT Secure Storage for preferences?
/// - Unnecessary encryption overhead for non-sensitive data.
/// - Secure Storage on Android can be slow (10-50ms per read).
/// - Locale and theme choices are not secrets.
///
/// Why NOT Drift for preferences?
/// - Overkill: we don't need SQL queries, indices, or relational integrity
///   for "which locale did the user pick?"
/// - Drift requires code generation and schema management for even
///   the simplest key-value storage.
@lazySingleton
class HiveCacheDatasource {
  Box? _preferencesBox;

  /// Initialize Hive and open the preferences box.
  Future<void> init() async {
    _preferencesBox = await Hive.openBox(StorageKeys.preferencesBox);
  }

  Box get _box {
    if (_preferencesBox == null || !_preferencesBox!.isOpen) {
      throw StateError(
        'Hive preferences box not initialized. Call init() first.',
      );
    }
    return _preferencesBox!;
  }

  // ─── Locale ─────────────────────────────────────────────────────────
  String? getLocale() => _box.get(StorageKeys.localeKey) as String?;

  Future<void> setLocale(String locale) =>
      _box.put(StorageKeys.localeKey, locale);

  // ─── Theme ──────────────────────────────────────────────────────────
  String? getThemeMode() => _box.get(StorageKeys.themeKey) as String?;

  Future<void> setThemeMode(String mode) =>
      _box.put(StorageKeys.themeKey, mode);

  // ─── Last Sync Timestamp ────────────────────────────────────────────
  DateTime? getLastSyncTimestamp() {
    final ms = _box.get(StorageKeys.lastSyncTimestamp) as int?;
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> setLastSyncTimestamp(DateTime timestamp) =>
      _box.put(StorageKeys.lastSyncTimestamp, timestamp.millisecondsSinceEpoch);

  // ─── Feature Flags ──────────────────────────────────────────────────
  bool getPerformanceOverlayEnabled() =>
      _box.get(StorageKeys.performanceOverlayEnabled, defaultValue: false)
          as bool;

  Future<void> setPerformanceOverlayEnabled(bool enabled) =>
      _box.put(StorageKeys.performanceOverlayEnabled, enabled);

  bool getOptimizedRenderingEnabled() =>
      _box.get(StorageKeys.optimizedRenderingEnabled, defaultValue: true)
          as bool;

  Future<void> setOptimizedRenderingEnabled(bool enabled) =>
      _box.put(StorageKeys.optimizedRenderingEnabled, enabled);

  bool getUseIsolateForCompute() =>
      _box.get(StorageKeys.useIsolateForCompute, defaultValue: true) as bool;

  Future<void> setUseIsolateForCompute(bool useIsolate) =>
      _box.put(StorageKeys.useIsolateForCompute, useIsolate);

  bool getBiometricEnabled() =>
      _box.get(StorageKeys.biometricEnabled, defaultValue: false) as bool;

  Future<void> setBiometricEnabled(bool enabled) =>
      _box.put(StorageKeys.biometricEnabled, enabled);

  bool getOnboardingComplete() =>
      _box.get(StorageKeys.onboardingComplete, defaultValue: false) as bool;

  Future<void> setOnboardingComplete(bool complete) =>
      _box.put(StorageKeys.onboardingComplete, complete);

  // ─── Clear All ──────────────────────────────────────────────────────
  Future<void> clearAll() => _box.clear();
}
