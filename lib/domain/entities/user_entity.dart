import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_entity.freezed.dart';

enum AuthProvider {
  email,
  google,
  anonymous,
}

/// Domain entity for the authenticated user.
@freezed
abstract class UserEntity with _$UserEntity {
  const factory UserEntity({
    required String id,
    String? email,
    String? displayName,
    String? photoUrl,
    required AuthProvider authProvider,
    @Default(false) bool isAnonymous,
  }) = _UserEntity;
}
