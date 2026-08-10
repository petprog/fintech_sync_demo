import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fintech_sync_demo/data/datasources/local/secure/secure_storage_datasource.dart';
import 'package:fintech_sync_demo/data/datasources/native/native_security_channel.dart';
import 'package:fintech_sync_demo/data/repositories/security_repository_impl.dart';

class MockSecureStorageDatasource extends Mock
    implements SecureStorageDatasource {}

class MockNativeSecurityChannel extends Mock implements NativeSecurityChannel {}

void main() {
  late MockSecureStorageDatasource mockSecureStorage;
  late MockNativeSecurityChannel mockNativeChannel;
  late SecurityRepositoryImpl repository;

  setUp(() {
    mockSecureStorage = MockSecureStorageDatasource();
    mockNativeChannel = MockNativeSecurityChannel();
    repository = SecurityRepositoryImpl(mockSecureStorage, mockNativeChannel);
  });

  group('SecurityRepositoryImpl', () {
    test('setPin hashes PIN and stores it in secure storage', () async {
      when(() => mockSecureStorage.savePinHash(any())).thenAnswer((_) async {});

      final result = await repository.setPin('123456');

      expect(result.isRight(), true);
      verify(() => mockSecureStorage.savePinHash(any())).called(1);
    });

    test(
      'verifyPin returns true when entered PIN hash matches stored hash',
      () async {
        // First set PIN to compute expected hash
        String? savedHash;
        when(() => mockSecureStorage.savePinHash(any())).thenAnswer((
          inv,
        ) async {
          savedHash = inv.positionalArguments[0] as String;
        });

        await repository.setPin('123456');

        when(
          () => mockSecureStorage.getPinHash(),
        ).thenAnswer((_) async => savedHash);

        final result = await repository.verifyPin('123456');
        expect(result, const Right(true));
      },
    );

    test('verifyCertificate delegates to native security channel', () async {
      when(
        () => mockNativeChannel.verifyCertificate('api.demo-fintech.app'),
      ).thenAnswer((_) async => true);

      final result = await repository.verifyCertificate('api.demo-fintech.app');

      expect(result, const Right(true));
      verify(
        () => mockNativeChannel.verifyCertificate('api.demo-fintech.app'),
      ).called(1);
    });
  });
}
