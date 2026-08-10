import 'package:freezed_annotation/freezed_annotation.dart';

import 'transaction_entity.dart';

part 'conflict_result.freezed.dart';

/// Result of a conflict resolution attempt.
///
/// [Interview note]: This is a sealed union — exactly one of two cases.
/// Using Freezed's union types gives us exhaustive `when`/`map` in the UI
/// so we can't accidentally ignore a conflict state.
///
/// - `resolved`: The conflict was auto-resolved (e.g., by LWW or safe-field merge).
///   The merged transaction is ready to be written back.
/// - `requiresManualResolution`: Conflicting fields that are too important
///   to auto-merge (amount, status) — the user must choose.
@freezed
abstract class ConflictResult with _$ConflictResult {
  /// Conflict was automatically resolved. Use the merged transaction.
  const factory ConflictResult.resolved({
    required TransactionEntity mergedTransaction,

    /// Which strategy resolved it — useful for audit logging.
    required String strategyUsed,
  }) = ConflictResolved;

  /// Conflict cannot be auto-resolved. Present both versions to the user.
  const factory ConflictResult.requiresManualResolution({
    required TransactionEntity localVersion,
    required TransactionEntity serverVersion,

    /// The specific fields that conflict (e.g., ["amount", "status"]).
    required List<String> conflictingFields,
  }) = ConflictRequiresManualResolution;
}
