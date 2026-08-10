import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/transaction_entity.dart';
import '../../bloc/sync/sync_bloc.dart';
import '../../bloc/transactions/transactions_bloc.dart';
import '../../widgets/transaction_row.dart';

/// Transactions Page — the primary demonstration screen.
///
/// ╔══════════════════════════════════════════════════════════════════════════╗
/// ║  INTERVIEW TALKING POINTS — PERFORMANCE                               ║
/// ╠══════════════════════════════════════════════════════════════════════════╣
/// ║                                                                        ║
/// ║  1. ListView.builder: Only builds visible items + a small buffer.     ║
/// ║     A ListView(children: [...]) would build ALL 120+ items upfront.   ║
/// ║                                                                        ║
/// ║  2. RepaintBoundary: Each row is wrapped so that when one row's       ║
/// ║     sync status changes, only THAT row repaints — not the entire      ║
/// ║     list. Visible in Flutter DevTools as isolated repaint regions.    ║
/// ║                                                                        ║
/// ║  3. Before/After Toggle (debug flag):                                  ║
/// ║     - "Unoptimized": The entire BlocBuilder rebuilds on every state   ║
/// ║       change, including the scroll position, headers, everything.     ║
/// ║     - "Optimized": Uses BlocSelector to scope rebuilds to only the   ║
/// ║       transaction list, and const widgets for static content.         ║
/// ║     Toggle via the debug icon in the app bar → visible difference     ║
/// ║     in Flutter DevTools timeline.                                     ║
/// ║                                                                        ║
/// ║  4. Cursor-based pagination (30 items/page):                          ║
/// ║     - Avoids the "page drift" problem of offset-based pagination     ║
/// ║       (where new items shift pages, causing duplicates/skips).        ║
/// ║     - The cursor is the last item's ID, which is stable.              ║
/// ║                                                                        ║
/// ╚══════════════════════════════════════════════════════════════════════════╝
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _scrollController = ScrollController();

  /// Debug toggle: when false, uses the "unoptimized" rebuild pattern.
  bool _useOptimizedRendering = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    context.read<TransactionsBloc>().add(TransactionsLoadRequested());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<TransactionsBloc>().add(TransactionsLoadMoreRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          // ─── Sync Status Indicator ────────────────────────────────
          BlocBuilder<SyncBloc, SyncBlocState>(
            builder: (context, state) {
              if (state is SyncBlocSyncing) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),

          // ─── Performance Toggle (debug only) ──────────────────────
          if (kDebugMode)
            IconButton(
              icon: Icon(
                _useOptimizedRendering ? Icons.speed : Icons.speed_outlined,
                color: _useOptimizedRendering
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              tooltip: _useOptimizedRendering
                  ? 'Optimized (tap for unoptimized)'
                  : 'Unoptimized (tap for optimized)',
              onPressed: () {
                setState(() {
                  _useOptimizedRendering = !_useOptimizedRendering;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _useOptimizedRendering
                          ? '✅ Optimized: BlocSelector + RepaintBoundary'
                          : '⚠️ Unoptimized: Full subtree rebuilds',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),

          // ─── Manual Sync Button ───────────────────────────────────
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () {
              context.read<SyncBloc>().add(SyncManualTrigger());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Debug Banner: Queue Depth + Last Sync Duration ────────
          if (kDebugMode) _buildDebugBanner(theme),

          // ─── Transaction List ─────────────────────────────────────
          Expanded(
            child: _useOptimizedRendering
                ? _buildOptimizedList(theme)
                : _buildUnoptimizedList(theme),
          ),
        ],
      ),
    );
  }

  /// Debug banner showing sync queue depth and last sync duration.
  Widget _buildDebugBanner(ThemeData theme) {
    return BlocBuilder<SyncBloc, SyncBlocState>(
      builder: (context, state) {
        final queueDepth = state is SyncBlocIdle ? state.queueDepth : 0;
        final lastDuration = state is SyncBlocIdle
            ? state.lastSyncDuration?.inMilliseconds
            : null;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.bug_report,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Queue: $queueDepth pending',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(width: 16),
              if (lastDuration != null)
                Text(
                  'Last sync: ${lastDuration}ms',
                  style: theme.textTheme.labelSmall,
                ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _useOptimizedRendering
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _useOptimizedRendering ? 'OPTIMIZED' : 'UNOPTIMIZED',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: _useOptimizedRendering ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// OPTIMIZED: Uses BlocSelector to only rebuild when transactions change,
  /// and wraps each row in a RepaintBoundary.
  Widget _buildOptimizedList(ThemeData theme) {
    return BlocSelector<
      TransactionsBloc,
      TransactionsState,
      List<TransactionEntity>
    >(
      selector: (state) => state.transactions,
      builder: (context, transactions) {
        if (context.read<TransactionsBloc>().state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (transactions.isEmpty) {
          return _buildEmptyState(theme);
        }

        return RefreshIndicator(
          onRefresh: () async {
            context.read<TransactionsBloc>().add(
              TransactionsRefreshRequested(),
            );
          },
          child: ListView.builder(
            controller: _scrollController,
            itemCount: transactions.length + 1,
            itemBuilder: (context, index) {
              if (index == transactions.length) {
                return _buildLoadMoreIndicator();
              }

              // ── RepaintBoundary per row ────────────────────────────
              return RepaintBoundary(
                child: TransactionRow(
                  transaction: transactions[index],
                  onTap: () {
                    // Navigate to detail page
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// UNOPTIMIZED: Rebuilds the entire subtree on every state change.
  /// This is deliberately worse — toggle it and compare in DevTools.
  Widget _buildUnoptimizedList(ThemeData theme) {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      // No selector — rebuilds on ANY state property change
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.transactions.isEmpty) {
          return _buildEmptyState(theme);
        }

        // No RepaintBoundary — every row repaints together
        return RefreshIndicator(
          onRefresh: () async {
            context.read<TransactionsBloc>().add(
              TransactionsRefreshRequested(),
            );
          },
          child: ListView.builder(
            controller: _scrollController,
            itemCount: state.transactions.length + 1,
            itemBuilder: (context, index) {
              if (index == state.transactions.length) {
                return _buildLoadMoreIndicator();
              }

              // No RepaintBoundary — deliberately unoptimized
              return TransactionRow(
                transaction: state.transactions[index],
                onTap: () {},
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No transactions yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreIndicator() {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, state) {
        if (state.isLoadingMore) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        if (state.hasReachedEnd) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Text(
                'All transactions loaded',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
