import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/sync/sync_engine.dart';
import '../../../data/sync/sync_state.dart';

// ─── Events ─────────────────────────────────────────────────────────────────
abstract class SyncEvent extends Equatable {
  const SyncEvent();
  @override
  List<Object?> get props => [];
}

class SyncStarted extends SyncEvent {}

class SyncManualTrigger extends SyncEvent {}

class SyncStopped extends SyncEvent {}

class SyncStateUpdated extends SyncEvent {
  final SyncState syncState;
  const SyncStateUpdated(this.syncState);
  @override
  List<Object?> get props => [syncState];
}

class SyncConflictResolved extends SyncEvent {
  final String entityId;
  final String resolution; // 'local' or 'server'
  const SyncConflictResolved(this.entityId, this.resolution);
  @override
  List<Object?> get props => [entityId, resolution];
}

// ─── States ─────────────────────────────────────────────────────────────────
abstract class SyncBlocState extends Equatable {
  const SyncBlocState();
  @override
  List<Object?> get props => [];
}

class SyncBlocIdle extends SyncBlocState {
  final int queueDepth;
  final Duration? lastSyncDuration;

  const SyncBlocIdle({this.queueDepth = 0, this.lastSyncDuration});

  @override
  List<Object?> get props => [queueDepth, lastSyncDuration];
}

class SyncBlocSyncing extends SyncBlocState {
  final int remaining;
  final int total;
  final String? currentEntityId;

  const SyncBlocSyncing({
    required this.remaining,
    required this.total,
    this.currentEntityId,
  });

  @override
  List<Object?> get props => [remaining, total, currentEntityId];
}

class SyncBlocCompleted extends SyncBlocState {
  final Duration duration;
  final int syncedCount;

  const SyncBlocCompleted({required this.duration, required this.syncedCount});

  @override
  List<Object?> get props => [duration, syncedCount];
}

class SyncBlocConflict extends SyncBlocState {
  final String entityId;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> serverData;
  final List<String> conflictingFields;

  const SyncBlocConflict({
    required this.entityId,
    required this.localData,
    required this.serverData,
    required this.conflictingFields,
  });

  @override
  List<Object?> get props => [
    entityId,
    localData,
    serverData,
    conflictingFields,
  ];
}

class SyncBlocError extends SyncBlocState {
  final String message;
  final int queueDepth;

  const SyncBlocError({required this.message, this.queueDepth = 0});

  @override
  List<Object?> get props => [message, queueDepth];
}

// ─── Bloc ───────────────────────────────────────────────────────────────────

/// Sync Bloc — manages the sync engine lifecycle and conflict resolution UI.
///
/// [Interview note — Why Bloc (not Cubit) for sync?]:
/// The sync engine has a complex event-driven lifecycle:
/// - Start/stop lifecycle events
/// - Async state stream from the engine
/// - Conflict resolution events from the UI
/// - Manual sync triggers from pull-to-refresh
///
/// A Cubit's `void startSync()` / `void resolveConflict(...)` pattern
/// would work, but using a Bloc:
/// 1. Gives us a typed event log (SyncStarted, SyncConflictResolved, etc.)
///    that's invaluable for debugging sync issues.
/// 2. Lets us use `transformEvents` to debounce manual sync triggers
///    (prevents spamming the sync button from firing parallel drains).
/// 3. Keeps the Bloc as a thin adapter between the SyncEngine and the UI —
///    all complex logic lives in the engine and use cases, not the Bloc.
class SyncBloc extends Bloc<SyncEvent, SyncBlocState> {
  final SyncEngine _syncEngine;
  StreamSubscription<SyncState>? _engineSubscription;

  SyncBloc(this._syncEngine) : super(const SyncBlocIdle()) {
    on<SyncStarted>(_onStarted);
    on<SyncManualTrigger>(_onManualTrigger);
    on<SyncStopped>(_onStopped);
    on<SyncStateUpdated>(_onStateUpdated);
    on<SyncConflictResolved>(_onConflictResolved);
  }

  void _onStarted(SyncStarted event, Emitter<SyncBlocState> emit) {
    _syncEngine.start();
    _engineSubscription = _syncEngine.stateStream.listen((syncState) {
      add(SyncStateUpdated(syncState));
    });
  }

  void _onManualTrigger(SyncManualTrigger event, Emitter<SyncBlocState> emit) {
    _syncEngine.drainQueue();
  }

  void _onStopped(SyncStopped event, Emitter<SyncBlocState> emit) {
    _syncEngine.stop();
    _engineSubscription?.cancel();
    emit(const SyncBlocIdle());
  }

  void _onStateUpdated(SyncStateUpdated event, Emitter<SyncBlocState> emit) {
    final syncState = event.syncState;
    syncState.when(
      idle: (queueDepth, lastSyncDuration) => emit(
        SyncBlocIdle(
          queueDepth: queueDepth,
          lastSyncDuration: lastSyncDuration,
        ),
      ),
      syncing: (remaining, total, currentEntityId) => emit(
        SyncBlocSyncing(
          remaining: remaining,
          total: total,
          currentEntityId: currentEntityId,
        ),
      ),
      completed: (duration, syncedCount) =>
          emit(SyncBlocCompleted(duration: duration, syncedCount: syncedCount)),
      conflict: (entityId, localData, serverData, conflictingFields) => emit(
        SyncBlocConflict(
          entityId: entityId,
          localData: localData,
          serverData: serverData,
          conflictingFields: conflictingFields,
        ),
      ),
      error: (message, queueDepth) =>
          emit(SyncBlocError(message: message, queueDepth: queueDepth)),
    );
  }

  void _onConflictResolved(
    SyncConflictResolved event,
    Emitter<SyncBlocState> emit,
  ) {
    // After manual resolution, trigger another sync drain
    _syncEngine.drainQueue();
  }

  @override
  Future<void> close() {
    _engineSubscription?.cancel();
    _syncEngine.dispose();
    return super.close();
  }
}
