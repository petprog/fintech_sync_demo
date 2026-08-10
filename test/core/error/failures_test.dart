import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/core/error/failures.dart';

void main() {
  group('Failures', () {
    test('ServerFailure props and equality', () {
      const failure1 = ServerFailure(message: 'Server Error', statusCode: 500);
      const failure2 = ServerFailure(message: 'Server Error', statusCode: 500);
      const failure3 = ServerFailure(message: 'Not Found', statusCode: 404);

      expect(failure1, equals(failure2));
      expect(failure1, isNot(equals(failure3)));
      expect(failure1.props, ['Server Error', null, 500]);
    });

    test('CacheFailure props and equality', () {
      const failure1 = CacheFailure(message: 'Cache Error', code: 'C01');
      const failure2 = CacheFailure(message: 'Cache Error', code: 'C01');

      expect(failure1, equals(failure2));
      expect(failure1.props, ['Cache Error', 'C01']);
    });

    test('NetworkFailure default message', () {
      const failure = NetworkFailure();
      expect(failure.message, 'No internet connection');
    });

    test('SyncFailure props and SyncFailureType enum values', () {
      const failure = SyncFailure(
        message: 'Conflict occurred',
        entityId: 'tx-123',
        type: SyncFailureType.conflict,
      );

      expect(failure.entityId, 'tx-123');
      expect(failure.type, SyncFailureType.conflict);
      expect(failure.props, [
        'Conflict occurred',
        null,
        'tx-123',
        SyncFailureType.conflict,
      ]);
    });

    test('PlatformFailure equality', () {
      const failure1 = PlatformFailure(message: 'Channel error');
      const failure2 = PlatformFailure(message: 'Channel error');
      expect(failure1, equals(failure2));
    });
  });
}
