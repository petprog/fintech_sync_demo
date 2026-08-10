import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/sync/sync_bloc.dart';
import '../../bloc/transactions/transactions_bloc.dart';
import '../../widgets/transaction_row.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          // Sync status indicator
          BlocBuilder<SyncBloc, SyncBlocState>(
            builder: (context, state) {
              IconData icon;
              Color color;
              if (state is SyncBlocSyncing) {
                icon = Icons.sync;
                color = AppTheme.syncSyncing;
              } else if (state is SyncBlocError) {
                icon = Icons.sync_problem;
                color = AppTheme.syncFailed;
              } else {
                icon = Icons.cloud_done_outlined;
                color = AppTheme.syncSynced;
              }
              return IconButton(
                icon: Icon(icon, color: color),
                onPressed: () {
                  context.read<SyncBloc>().add(SyncManualTrigger());
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              // Navigate to settings
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Welcome Header ─────────────────────────────────────
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                final name = state is AuthAuthenticated
                    ? state.user.displayName ?? 'User'
                    : 'Guest';
                return Text(
                  'Hello, $name',
                  style: theme.textTheme.headlineLarge,
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              'Your financial overview',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),

            // ─── Balance Card ───────────────────────────────────────
            _buildBalanceCard(context, theme),
            const SizedBox(height: 24),

            // ─── Quick Actions ──────────────────────────────────────
            Row(
              children: [
                _buildQuickAction(
                  context,
                  theme,
                  icon: Icons.add,
                  label: 'Send',
                  color: AppTheme.syncSynced,
                ),
                const SizedBox(width: 12),
                _buildQuickAction(
                  context,
                  theme,
                  icon: Icons.arrow_downward,
                  label: 'Receive',
                  color: AppTheme.syncSyncing,
                ),
                const SizedBox(width: 12),
                _buildQuickAction(
                  context,
                  theme,
                  icon: Icons.history,
                  label: 'History',
                  color: AppTheme.syncPending,
                ),
                const SizedBox(width: 12),
                _buildQuickAction(
                  context,
                  theme,
                  icon: Icons.more_horiz,
                  label: 'More',
                  color: AppTheme.syncConflict,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ─── Recent Transactions ────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Transactions', style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: () {
                    // Navigate to full transactions list
                  },
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            BlocBuilder<TransactionsBloc, TransactionsState>(
              builder: (context, state) {
                if (state.isLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final recentTx = state.transactions.take(5).toList();
                if (recentTx.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'No transactions yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: recentTx
                        .map(
                          (tx) => TransactionRow(transaction: tx, onTap: () {}),
                        )
                        .toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.syncSynced,
            AppTheme.syncSynced.withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.syncSynced.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Balance',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'NGN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '₦1,250,000.00',
            style: theme.textTheme.displayLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Updated ${DateFormatter.formatRelative(DateTime.now().subtract(const Duration(minutes: 5)))}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(
    BuildContext context,
    ThemeData theme, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
