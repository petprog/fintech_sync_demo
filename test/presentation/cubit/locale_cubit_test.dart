import 'package:flutter_test/flutter_test.dart';

import 'package:fintech_sync_demo/presentation/cubit/locale/locale_cubit.dart';
import 'package:fintech_sync_demo/data/datasources/local/hive/hive_cache_datasource.dart';

import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';

class MockHiveCacheDatasource extends Mock implements HiveCacheDatasource {}

void main() {
  late MockHiveCacheDatasource mockCache;

  setUp(() {
    mockCache = MockHiveCacheDatasource();
    when(() => mockCache.getLocale()).thenReturn(null);
    when(() => mockCache.setLocale(any())).thenAnswer((_) async {});
  });

  group('LocaleCubit', () {
    test('initial state is English when no stored locale', () {
      final cubit = LocaleCubit(mockCache);
      expect(cubit.state, const Locale('en'));
      cubit.close();
    });

    test('initial state loads from Hive cache', () {
      when(() => mockCache.getLocale()).thenReturn('ar');
      final cubit = LocaleCubit(mockCache);
      expect(cubit.state, const Locale('ar'));
      cubit.close();
    });

    test('changeLocale emits new locale and persists to Hive', () {
      final cubit = LocaleCubit(mockCache);
      cubit.changeLocale(const Locale('fr'));
      expect(cubit.state, const Locale('fr'));
      verify(() => mockCache.setLocale('fr')).called(1);
      cubit.close();
    });

    test('supportedLocales contains en, fr, ar', () {
      expect(LocaleCubit.supportedLocales, hasLength(3));
      expect(
        LocaleCubit.supportedLocales,
        containsAll([
          const Locale('en'),
          const Locale('fr'),
          const Locale('ar'),
        ]),
      );
    });
  });
}
