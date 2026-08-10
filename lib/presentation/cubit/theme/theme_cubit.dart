import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/datasources/local/hive/hive_cache_datasource.dart';

/// Theme Cubit — simple dark/light mode toggle.
class ThemeCubit extends Cubit<ThemeMode> {
  final HiveCacheDatasource _cache;

  ThemeCubit(this._cache) : super(_loadInitialTheme(_cache));

  static ThemeMode _loadInitialTheme(HiveCacheDatasource cache) {
    final stored = cache.getThemeMode();
    return stored == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  void toggleTheme() {
    final newMode =
        state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _cache.setThemeMode(newMode == ThemeMode.dark ? 'dark' : 'light');
    emit(newMode);
  }

  void setTheme(ThemeMode mode) {
    _cache.setThemeMode(mode == ThemeMode.dark ? 'dark' : 'light');
    emit(mode);
  }
}
