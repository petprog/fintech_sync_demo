import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/datasources/local/hive/hive_cache_datasource.dart';

/// Locale Cubit — simple state management for locale switching.
///
/// [Interview note — Why Cubit (not Bloc) here?]:
/// Locale switching is a simple state toggle with no complex events:
/// - Input: a Locale value.
/// - Output: a Locale value.
/// - No side effects, no async operations, no event log needed.
///
/// Using a full Bloc here would add boilerplate (event classes, `on<Event>`
/// handlers) for zero benefit. The Cubit's `emit(newState)` pattern is
/// perfectly sufficient.
///
/// This is a deliberate contrast to AuthBloc and SyncBloc, where the full
/// Bloc pattern IS justified by complex event flows. Having both patterns
/// in the codebase lets me speak to the trade-off in interviews:
/// "I use Cubit when the state change is a simple function call,
/// and Bloc when I need a typed event log and event transformations."
class LocaleCubit extends Cubit<Locale> {
  final HiveCacheDatasource _cache;

  LocaleCubit(this._cache) : super(_loadInitialLocale(_cache));

  static Locale _loadInitialLocale(HiveCacheDatasource cache) {
    final stored = cache.getLocale();
    if (stored != null) {
      final parts = stored.split('_');
      return Locale(parts[0], parts.length > 1 ? parts[1] : null);
    }
    return const Locale('en');
  }

  /// Switch to a new locale.
  void changeLocale(Locale locale) {
    _cache.setLocale(locale.toLanguageTag());
    emit(locale);
  }

  /// Get the list of supported locales.
  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('fr'),
    Locale('ar'),
  ];
}
