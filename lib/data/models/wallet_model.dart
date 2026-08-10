import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/wallet_entity.dart';

part 'wallet_model.freezed.dart';
part 'wallet_model.g.dart';

@freezed
abstract class WalletModel with _$WalletModel {
  const WalletModel._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory WalletModel({
    required String id,
    required double balance,
    required String currency,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'last_updated') required DateTime lastUpdated,
  }) = _WalletModel;

  factory WalletModel.fromJson(Map<String, dynamic> json) =>
      _$WalletModelFromJson(json);

  WalletEntity toEntity() => WalletEntity(
        id: id,
        balance: balance,
        currency: currency,
        userId: userId,
        lastUpdated: lastUpdated,
      );

  static WalletModel fromEntity(WalletEntity entity) => WalletModel(
        id: entity.id,
        balance: entity.balance,
        currency: entity.currency,
        userId: entity.userId,
        lastUpdated: entity.lastUpdated,
      );
}
