import 'package:flutter/material.dart';

import '../../../domain/entities/transaction_entity.dart';
import '../../../core/theme/app_theme.dart';

/// Sync status chip — color-coded indicator for each transaction.
///
/// [Interview note — Performance]:
/// This widget uses `const` constructors where possible and has no
/// internal state, making it cheap to rebuild. Wrapping the transaction
/// row in a RepaintBoundary means this chip's repaint doesn't affect
/// other rows.
class SyncStatusChip extends StatelessWidget {
  final SyncStatus status;

  const SyncStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _statusColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: _statusColor.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == SyncStatus.syncing)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: _statusColor,
              ),
            )
          else
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _statusColor,
              ),
            ),
          const SizedBox(width: 4),
          Text(
            _statusLabel,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _statusColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Color get _statusColor {
    switch (status) {
      case SyncStatus.pending:
        return AppTheme.syncPending;
      case SyncStatus.syncing:
        return AppTheme.syncSyncing;
      case SyncStatus.synced:
        return AppTheme.syncSynced;
      case SyncStatus.conflict:
        return AppTheme.syncConflict;
      case SyncStatus.failed:
        return AppTheme.syncFailed;
    }
  }

  String get _statusLabel {
    switch (status) {
      case SyncStatus.pending:
        return 'PENDING';
      case SyncStatus.syncing:
        return 'SYNCING';
      case SyncStatus.synced:
        return 'SYNCED';
      case SyncStatus.conflict:
        return 'CONFLICT';
      case SyncStatus.failed:
        return 'FAILED';
    }
  }
}
