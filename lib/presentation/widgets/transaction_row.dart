import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/transaction_entity.dart';
import 'sync_status_chip.dart';

/// A single transaction row in the list.
///
/// [Interview note — Performance]:
/// - `const` constructor where possible for compile-time constant optimization.
/// - Wrapped in `RepaintBoundary` by the parent (TransactionsPage) so that
///   this row's repaint doesn't dirty other rows in the ListView.
/// - No `setState` or internal state — purely driven by props.
class TransactionRow extends StatelessWidget {
  final TransactionEntity transaction;
  final VoidCallback? onTap;

  const TransactionRow({
    super.key,
    required this.transaction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCredit = transaction.type == TransactionType.credit;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // ─── Category Icon ──────────────────────────────────────
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (isCredit ? AppTheme.syncSynced : AppTheme.syncFailed)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _categoryIcon(transaction.category),
                color: isCredit ? AppTheme.syncSynced : AppTheme.syncFailed,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // ─── Description + Counterparty ─────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.description,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        transaction.counterparty.isNotEmpty
                            ? transaction.counterparty
                            : transaction.category,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '·',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormatter.formatRelative(transaction.createdAt),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ─── Amount + Sync Status ───────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isCredit ? '+' : '-'}₦${transaction.amount.toStringAsFixed(2)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: isCredit ? AppTheme.syncSynced : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                SyncStatusChip(status: transaction.syncStatus),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'food':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'entertainment':
        return Icons.movie;
      case 'utilities':
        return Icons.bolt;
      case 'shopping':
        return Icons.shopping_bag;
      case 'salary':
        return Icons.account_balance;
      case 'transfer':
        return Icons.swap_horiz;
      default:
        return Icons.receipt_long;
    }
  }
}
