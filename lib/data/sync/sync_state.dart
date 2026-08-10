import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_state.freezed.dart';

/// State of the sync engine, exposed to the UI via SyncBloc.
///
/// [Interview note]: Using a sealed union (Freezed) for sync state gives us
/// exhaustive matching in the UI. The BlocBuilder can use `state.when()` and
/// the compiler ensures every state is handled.
@freezed
class SyncState with _$SyncState {
  /// Sync engine is idle — no pending mutations or not connected.
  const factory SyncState.idle({
    @Default(0) int queueDepth,
    Duration? lastSyncDuration,
  }) = SyncIdle;

  /// Sync is actively draining the queue.
  const factory SyncState.syncing({
    required int remaining,
    required int total,
    String? currentEntityId,
  }) = SyncSyncing;

  /// Sync completed successfully.
  const factory SyncState.completed({
    required Duration duration,
    required int syncedCount,
  }) = SyncCompleted;

  /// A conflict was detected that requires user intervention.
  const factory SyncState.conflict({
    required String entityId,
    required Map<String, dynamic> localData,
    required Map<String, dynamic> serverData,
    required List<String> conflictingFields,
  }) = SyncConflict;

  /// Sync encountered an error.
  const factory SyncState.error({
    required String message,
    @Default(0) int queueDepth,
  }) = SyncError;
}
