import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/transaction_entity.dart';

part 'transaction_model.freezed.dart';
part 'transaction_model.g.dart';

/// Data model for Transaction — bridges JSON/Drift and the domain entity.
///
/// [Interview note]: The model lives in the data layer and knows about
/// serialization concerns (JSON keys, type adapters). The domain entity
/// is pure — no serialization annotations. This separation means a
/// backend API change (e.g., renaming a JSON field) only affects the
/// model, not the entity or any business logic that depends on it.
@freezed
abstract class TransactionModel with _$TransactionModel {
  const TransactionModel._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory TransactionModel({
    required String id,
    required double amount,
    required String currency,
    required String type,
    required String status,
    required String description,
    @Default('') String note,
    @Default([]) List<String> tags,
    @Default('') String counterparty,
    @Default('general') String category,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'updated_at') required DateTime updatedAt,
    @JsonKey(name: 'sync_status') @Default('synced') String syncStatus,
    @JsonKey(name: 'server_version') @Default(0) int serverVersion,
    @JsonKey(name: 'wallet_id') String? walletId,
  }) = _TransactionModel;

  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      _$TransactionModelFromJson(json);

  /// Convert to domain entity.
  TransactionEntity toEntity() => TransactionEntity(
        id: id,
        amount: amount,
        currency: currency,
        type: _parseTransactionType(type),
        status: _parseTransactionStatus(status),
        description: description,
        note: note,
        tags: tags,
        counterparty: counterparty,
        category: category,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncStatus: _parseSyncStatus(syncStatus),
        serverVersion: serverVersion,
        walletId: walletId,
      );

  /// Create from domain entity.
  static TransactionModel fromEntity(TransactionEntity entity) =>
      TransactionModel(
        id: entity.id,
        amount: entity.amount,
        currency: entity.currency,
        type: entity.type.name,
        status: entity.status.name,
        description: entity.description,
        note: entity.note,
        tags: entity.tags,
        counterparty: entity.counterparty,
        category: entity.category,
        createdAt: entity.createdAt,
        updatedAt: entity.updatedAt,
        syncStatus: entity.syncStatus.name,
        serverVersion: entity.serverVersion,
        walletId: entity.walletId,
      );

  static TransactionType _parseTransactionType(String type) =>
      TransactionType.values.firstWhere(
        (e) => e.name == type,
        orElse: () => TransactionType.debit,
      );

  static TransactionStatus _parseTransactionStatus(String status) =>
      TransactionStatus.values.firstWhere(
        (e) => e.name == status,
        orElse: () => TransactionStatus.pending,
      );

  static SyncStatus _parseSyncStatus(String status) =>
      SyncStatus.values.firstWhere(
        (e) => e.name == status,
        orElse: () => SyncStatus.pending,
      );
}
