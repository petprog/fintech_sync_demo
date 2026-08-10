/// Storage key constants for the three storage tiers.
///
/// [Interview note]: We deliberately use three storage tiers to demonstrate
/// the trade-offs:
///
/// 1. **Flutter Secure Storage** (Keychain/Keystore):
///    - For secrets: PIN hash, tokens, API keys.
///    - Encrypted at the OS level; survives app reinstall on iOS.
///    - Slow for bulk reads; not suitable for structured queries.
///
/// 2. **Drift (SQLite)**:
///    - For structured, queryable data: transactions, sync queue.
///    - ACID transactions, indices, reactive streams.
///    - Overhead of SQL schema and migrations.
///
/// 3. **Hive CE**:
///    - For non-sensitive key-value cache: preferences, locale, theme.
///    - Fast reads/writes, no schema overhead.
///    - NOT encrypted by default — never store secrets here.
///    - No complex queries (it's a key-value store).
class StorageKeys {
  StorageKeys._();

  // ─── Secure Storage (Tier 1) ────────────────────────────────────────
  static const String pinHash = 'pin_hash';
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userId = 'user_id';

  // ─── Hive Boxes (Tier 3) ────────────────────────────────────────────
  static const String preferencesBox = 'preferences';
  static const String cacheBox = 'cache';

  // Hive keys within preferences box
  static const String localeKey = 'locale';
  static const String themeKey = 'theme_mode';
  static const String lastSyncTimestamp = 'last_sync_timestamp';
  static const String onboardingComplete = 'onboarding_complete';
  static const String performanceOverlayEnabled = 'perf_overlay';
  static const String optimizedRenderingEnabled = 'optimized_rendering';
  static const String useIsolateForCompute = 'use_isolate';
  static const String biometricEnabled = 'biometric_enabled';

  // ─── Drift Database (Tier 2) ────────────────────────────────────────
  static const String driftDatabaseName = 'fintech_sync.db';
}
