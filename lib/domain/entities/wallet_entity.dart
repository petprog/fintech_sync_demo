import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet_entity.freezed.dart';

/// Domain entity for a user's wallet / account balance.
@freezed
abstract class WalletEntity with _$WalletEntity {
  const factory WalletEntity({
    required String id,
    required double balance,
    required String currency,
    required String userId,
    required DateTime lastUpdated,
  }) = _WalletEntity;
}
