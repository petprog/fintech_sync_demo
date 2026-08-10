import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/data/datasources/local/hive/hive_cache_datasource.dart';
import 'package:fintech_sync_demo/presentation/cubit/theme/theme_cubit.dart';

class MockHiveCacheDatasource extends Mock implements HiveCacheDatasource {}

void main() {
  late MockHiveCacheDatasource mockCache;

  setUp(() {
    mockCache = MockHiveCacheDatasource();
    when(() => mockCache.getThemeMode()).thenReturn('dark');
    when(() => mockCache.setThemeMode(any())).thenAnswer((_) async {});
  });

  group('ThemeCubit', () {
    test('initial state defaults to dark when cached value is dark', () {
      final cubit = ThemeCubit(mockCache);
      expect(cubit.state, ThemeMode.dark);
      cubit.close();
    });

    test('toggleTheme switches dark to light and persists', () {
      final cubit = ThemeCubit(mockCache);
      cubit.toggleTheme();
      expect(cubit.state, ThemeMode.light);
      verify(() => mockCache.setThemeMode('light')).called(1);
      cubit.close();
    });
  });
}
