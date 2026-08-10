# FinSync — Flutter Fintech Sync & Security Demo

A production-quality Flutter portfolio app demonstrating **offline-first data sync with conflict resolution**, performance profiling, security, deep linking, localization, native platform integration, and CI/CD — built for senior Flutter interview walkthroughs.

## Quick Start

```bash
# 1. Get dependencies
flutter pub get

# 2. Generate code (Freezed, Drift, JSON, Injectable)
dart run build_runner build --delete-conflicting-outputs

# 3. Generate localizations
flutter gen-l10n

# 4. Run
flutter run
```

## Architecture

```
lib/
├── core/              # DI, routing, theme, network, utils
│   ├── constants/     # API endpoints, storage keys
│   ├── di/            # GetIt + Injectable
│   ├── error/         # Failure/Exception types
│   ├── network/       # Dio + interceptors (auth, retry, logging)
│   ├── router/        # GoRouter with deep link support
│   ├── theme/         # Dark-first fintech theme
│   └── utils/         # Isolate parser, date formatter
├── domain/            # Pure business logic (no framework dependencies)
│   ├── entities/      # Freezed value objects
│   ├── repositories/  # Abstract interfaces
│   └── usecases/      # Orchestration logic
├── data/              # Implementation details
│   ├── datasources/   # Local (Drift, Hive, SecureStorage), Remote (Mock, Firebase), Native
│   ├── models/        # Freezed + JSON serializable models
│   ├── repositories/  # Interface implementations
│   └── sync/          # SyncEngine + SyncState
└── presentation/      # UI layer
    ├── bloc/          # Auth, Sync, Transactions BLoCs
    ├── cubit/         # Locale, Theme Cubits
    ├── pages/         # Screens
    └── widgets/       # Reusable components
```

## Interview-Topic → Code Map

| Interview Area | Where It Lives |
|---|---|
| Offline sync + conflict resolution | `data/sync/sync_engine.dart`, `domain/usecases/resolve_conflict_usecase.dart` |
| Performance / jank / Isolates | `presentation/pages/transactions/transactions_page.dart`, `core/utils/isolate_parser.dart` |
| Clean Architecture / Repository pattern | `domain/repositories/*`, `data/repositories/*_impl.dart` |
| BLoC vs Cubit trade-off | `presentation/bloc/sync/sync_bloc.dart` vs `presentation/cubit/locale/locale_cubit.dart` |
| Deep linking / Universal Links | `core/router/app_router.dart`, `AndroidManifest.xml`, `Info.plist` |
| Firebase (Auth/Firestore/FCM/Crashlytics) | `data/datasources/remote/firebase/` (mock implementations active by default) |
| Native Platform Channels | `ios/Runner/CertPinning.swift`, `android/.../CertPinning.kt`, `data/datasources/native/native_security_channel.dart` |
| CI/CD (Actions/Codemagic/Shorebird) | `.github/workflows/ci.yml`, `codemagic.yaml`, `SHOREBIRD.md` |
| Testing pyramid | `test/`, `integration_test/`, `maestro/sync_flow.yaml` |
| Localization / RTL | `l10n/app_en.arb`, `l10n/app_ar.arb`, `l10n/app_fr.arb` |
| Security (PIN, Biometrics, TLS) | `data/repositories/security_repository_impl.dart`, `data/datasources/local/secure/` |
| Storage tier trade-offs | `core/constants/storage_keys.dart` (commentary) |

## Three Storage Tiers

| Tier | Technology | Purpose | Why This One |
|------|-----------|---------|-------------|
| 1 (Secure) | Flutter Secure Storage | Tokens, PIN hash | OS-level encryption (Keychain/Keystore) |
| 2 (Structured) | Drift (SQLite) | Transactions, sync queue | ACID transactions, indices, reactive streams |
| 3 (Cache) | Hive CE | Preferences, locale, theme | Fast KV reads, no schema overhead |

## Conflict Resolution Strategies

The sync engine implements **two** strategies — see `resolve_conflict_usecase.dart`:

1. **Last-Write-Wins (LWW)**: Compare `updatedAt` timestamps, newer version wins entirely.
2. **Field-Level Merge**: Auto-merge safe fields (note, tags), flag dangerous fields (amount, status) for manual resolution.

## Testing

```bash
# Unit + Widget tests
flutter test

# Run specific test file
flutter test test/domain/usecases/resolve_conflict_usecase_test.dart

# Integration tests (requires device/emulator)
flutter test integration_test/

# Maestro E2E (requires Maestro CLI)
maestro test maestro/sync_flow.yaml
```

## Documentation

- [PERFORMANCE.md](PERFORMANCE.md) — Before/after DevTools analysis
- [SHOREBIRD.md](SHOREBIRD.md) — OTA patching scope and worked example
- [codemagic.yaml](codemagic.yaml) — Documented Codemagic CI/CD config
