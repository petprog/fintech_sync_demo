import 'package:flutter_test/flutter_test.dart';
import 'package:fintech_sync_demo/data/models/user_model.dart';
import 'package:fintech_sync_demo/domain/entities/user_entity.dart';

void main() {
  group('UserModel', () {
    const model = UserModel(
      id: 'usr-1',
      email: 'john@example.com',
      displayName: 'John Doe',
      photoUrl: 'https://example.com/photo.png',
      authProvider: 'google',
      isAnonymous: false,
    );

    test('toEntity converts Model to UserEntity accurately', () {
      final entity = model.toEntity();
      expect(entity.id, 'usr-1');
      expect(entity.email, 'john@example.com');
      expect(entity.displayName, 'John Doe');
      expect(entity.authProvider, AuthProvider.google);
      expect(entity.isAnonymous, false);
    });

    test('fromEntity converts UserEntity to UserModel accurately', () {
      final entity = model.toEntity();
      final convertedModel = UserModel.fromEntity(entity);
      expect(convertedModel.id, model.id);
      expect(convertedModel.email, model.email);
      expect(convertedModel.authProvider, 'google');
    });

    test('fromJson and toJson serialization', () {
      final jsonMap = {
        'id': 'usr-2',
        'email': 'jane@example.com',
        'display_name': 'Jane Doe',
        'photo_url': null,
        'auth_provider': 'email',
        'is_anonymous': false,
      };

      final parsed = UserModel.fromJson(jsonMap);
      expect(parsed.id, 'usr-2');
      expect(parsed.displayName, 'Jane Doe');

      final outputJson = parsed.toJson();
      expect(outputJson['id'], 'usr-2');
      expect(outputJson['display_name'], 'Jane Doe');
    });
  });
}
