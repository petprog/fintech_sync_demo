import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/local/hive/hive_cache_datasource.dart';
import 'data/datasources/local/secure/secure_storage_datasource.dart';
import 'data/datasources/remote/mock/mock_auth_datasource.dart';
import 'data/datasources/remote/mock/mock_transaction_datasource.dart';
import 'data/sync/sync_engine.dart';
import 'domain/usecases/resolve_conflict_usecase.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/transaction_repository_impl.dart';
import 'data/datasources/local/drift/app_database.dart';
import 'l10n/generated/app_localizations.dart';
import 'presentation/bloc/auth/auth_bloc.dart';
import 'presentation/bloc/sync/sync_bloc.dart';
import 'presentation/bloc/transactions/transactions_bloc.dart';
import 'presentation/cubit/locale/locale_cubit.dart';
import 'presentation/cubit/theme/theme_cubit.dart';

/// Application entry point.
///
/// [Interview note — Initialization Order]:
/// 1. Hive (fast KV cache) — needed before reading preferences.
/// 2. DI container — registers all singletons.
/// 3. Database (Drift) — lazy, opens on first query.
/// 4. SyncEngine — starts listening for connectivity changes.
/// 5. UI — builds the widget tree with BLoC providers.
///
/// [Interview note — Firebase]:
/// Firebase initialization is commented out because this demo runs
/// with mock datasources by default. To enable Firebase:
/// 1. Add google-services.json (Android) and GoogleService-Info.plist (iOS).
/// 2. Uncomment the Firebase.initializeApp() call below.
/// 3. Switch DI environment from 'dev' to 'prod'.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── 1. Initialize Hive ──────────────────────────────────────────────
  await Hive.initFlutter();

  // ── 2. Initialize Hive Cache ────────────────────────────────────────
  final hiveCache = HiveCacheDatasource();
  await hiveCache.init();

  // ── 3. Initialize Firebase (uncomment when Firebase config is added) ─
  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // );
  // FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterError;

  // ── 4. Initialize core dependencies ─────────────────────────────────
  final secureStorage = SecureStorageDatasource();
  final database = AppDatabase();
  final mockAuthDatasource = MockAuthDatasource();
  final mockTransactionDatasource = MockTransactionDatasource();

  // ── 5. Initialize repositories ──────────────────────────────────────
  final authRepository = AuthRepositoryImpl(mockAuthDatasource, secureStorage);
  final transactionRepository = TransactionRepositoryImpl(database);

  // ── 6. Initialize sync engine ───────────────────────────────────────
  final resolveConflict = ResolveConflictUseCase();
  final syncEngine = SyncEngine(
    database: database,
    remoteDatasource: mockTransactionDatasource,
    resolveConflictUseCase: resolveConflict,
  );

  runApp(
    FinSyncApp(
      hiveCache: hiveCache,
      authRepository: authRepository,
      transactionRepository: transactionRepository,
      syncEngine: syncEngine,
    ),
  );
}

class FinSyncApp extends StatefulWidget {
  final HiveCacheDatasource hiveCache;
  final AuthRepositoryImpl authRepository;
  final TransactionRepositoryImpl transactionRepository;
  final SyncEngine syncEngine;

  const FinSyncApp({
    super.key,
    required this.hiveCache,
    required this.authRepository,
    required this.transactionRepository,
    required this.syncEngine,
  });

  @override
  State<FinSyncApp> createState() => _FinSyncAppState();
}

class _FinSyncAppState extends State<FinSyncApp> {
  late final AuthBloc _authBloc;
  late final SyncBloc _syncBloc;
  late final TransactionsBloc _transactionsBloc;
  late final LocaleCubit _localeCubit;
  late final ThemeCubit _themeCubit;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();

    _authBloc = AuthBloc(widget.authRepository);
    _syncBloc = SyncBloc(widget.syncEngine);
    _transactionsBloc = TransactionsBloc(widget.transactionRepository);
    _localeCubit = LocaleCubit(widget.hiveCache);
    _themeCubit = ThemeCubit(widget.hiveCache);

    _appRouter = AppRouter(authBloc: _authBloc);

    // Start the sync engine
    _syncBloc.add(SyncStarted());

    // Check initial auth state
    _authBloc.add(AuthCheckRequested());
  }

  @override
  void dispose() {
    _authBloc.close();
    _syncBloc.close();
    _transactionsBloc.close();
    _localeCubit.close();
    _themeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _syncBloc),
        BlocProvider.value(value: _transactionsBloc),
        BlocProvider.value(value: _localeCubit),
        BlocProvider.value(value: _themeCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return BlocListener<AuthBloc, AuthState>(
                listener: (context, state) {
                  // Force router refresh on auth state change
                  _appRouter.router.refresh();
                },
                child: MaterialApp.router(
                  title: 'FinSync',
                  debugShowCheckedModeBanner: false,

                  // ─── Theme ──────────────────────────────────────────
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,

                  // ─── Routing ────────────────────────────────────────
                  routerConfig: _appRouter.router,

                  // ─── Localization ───────────────────────────────────
                  locale: locale,
                  supportedLocales: LocaleCubit.supportedLocales,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
