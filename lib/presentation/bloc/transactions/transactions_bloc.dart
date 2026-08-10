import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/repositories/transaction_repository.dart';

// ─── Events ─────────────────────────────────────────────────────────────────
abstract class TransactionsEvent extends Equatable {
  const TransactionsEvent();
  @override
  List<Object?> get props => [];
}

class TransactionsLoadRequested extends TransactionsEvent {}

class TransactionsLoadMoreRequested extends TransactionsEvent {}

class TransactionsRefreshRequested extends TransactionsEvent {}

class TransactionCreateRequested extends TransactionsEvent {
  final TransactionEntity transaction;
  const TransactionCreateRequested(this.transaction);
  @override
  List<Object?> get props => [transaction];
}

class TransactionsStreamUpdated extends TransactionsEvent {
  final List<TransactionEntity> transactions;
  const TransactionsStreamUpdated(this.transactions);
  @override
  List<Object?> get props => [transactions];
}

// ─── States ─────────────────────────────────────────────────────────────────
class TransactionsState extends Equatable {
  final List<TransactionEntity> transactions;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasReachedEnd;
  final String? errorMessage;
  final String? lastCursor;

  const TransactionsState({
    this.transactions = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasReachedEnd = false,
    this.errorMessage,
    this.lastCursor,
  });

  TransactionsState copyWith({
    List<TransactionEntity>? transactions,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasReachedEnd,
    String? errorMessage,
    String? lastCursor,
  }) {
    return TransactionsState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasReachedEnd: hasReachedEnd ?? this.hasReachedEnd,
      errorMessage: errorMessage,
      lastCursor: lastCursor ?? this.lastCursor,
    );
  }

  @override
  List<Object?> get props => [
    transactions,
    isLoading,
    isLoadingMore,
    hasReachedEnd,
    errorMessage,
    lastCursor,
  ];
}

// ─── Bloc ───────────────────────────────────────────────────────────────────

/// Transactions Bloc — handles paginated loading and reactive updates.
class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  final TransactionRepository _repository;
  StreamSubscription<List<TransactionEntity>>? _watchSubscription;

  TransactionsBloc(this._repository) : super(const TransactionsState()) {
    on<TransactionsLoadRequested>(_onLoadRequested);
    on<TransactionsLoadMoreRequested>(_onLoadMore);
    on<TransactionsRefreshRequested>(_onRefresh);
    on<TransactionCreateRequested>(_onCreateTransaction);
    on<TransactionsStreamUpdated>(_onStreamUpdated);
  }

  Future<void> _onLoadRequested(
    TransactionsLoadRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    final result = await _repository.getTransactions();
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (transactions) {
        emit(
          state.copyWith(
            isLoading: false,
            transactions: transactions,
            hasReachedEnd: transactions.length < 30,
            lastCursor: transactions.isNotEmpty ? transactions.last.id : null,
          ),
        );

        // Start watching for real-time updates
        _watchSubscription?.cancel();
        _watchSubscription = _repository.watchTransactions().listen(
          (txs) => add(TransactionsStreamUpdated(txs)),
        );
      },
    );
  }

  Future<void> _onLoadMore(
    TransactionsLoadMoreRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    if (state.isLoadingMore || state.hasReachedEnd) return;

    emit(state.copyWith(isLoadingMore: true));

    final result = await _repository.getTransactions(cursor: state.lastCursor);

    result.fold(
      (failure) => emit(
        state.copyWith(isLoadingMore: false, errorMessage: failure.message),
      ),
      (newTransactions) => emit(
        state.copyWith(
          isLoadingMore: false,
          transactions: [...state.transactions, ...newTransactions],
          hasReachedEnd: newTransactions.length < 30,
          lastCursor: newTransactions.isNotEmpty
              ? newTransactions.last.id
              : state.lastCursor,
        ),
      ),
    );
  }

  Future<void> _onRefresh(
    TransactionsRefreshRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    final result = await _repository.getTransactions();
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (transactions) => emit(
        state.copyWith(
          transactions: transactions,
          hasReachedEnd: transactions.length < 30,
          lastCursor: transactions.isNotEmpty ? transactions.last.id : null,
        ),
      ),
    );
  }

  Future<void> _onCreateTransaction(
    TransactionCreateRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    final result = await _repository.createTransaction(event.transaction);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {}, // Stream update will pick up the new transaction
    );
  }

  void _onStreamUpdated(
    TransactionsStreamUpdated event,
    Emitter<TransactionsState> emit,
  ) {
    emit(state.copyWith(transactions: event.transactions));
  }

  @override
  Future<void> close() {
    _watchSubscription?.cancel();
    return super.close();
  }
}
