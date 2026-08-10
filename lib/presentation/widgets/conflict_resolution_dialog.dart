import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Conflict resolution dialog — presented when the sync engine detects
/// a field-level conflict that requires manual resolution.
///
/// [Interview note]: This dialog is the user-facing component of the
/// field-level merge strategy. It shows both versions side-by-side
/// and lets the user choose per-field or accept one version entirely.
class ConflictResolutionDialog extends StatelessWidget {
  final String entityId;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> serverData;
  final List<String> conflictingFields;
  final void Function(String resolution) onResolved;

  const ConflictResolutionDialog({
    super.key,
    required this.entityId,
    required this.localData,
    required this.serverData,
    required this.conflictingFields,
    required this.onResolved,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ─────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.syncConflict.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: AppTheme.syncConflict,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sync Conflict',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'This transaction was modified on another device',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ─── Conflicting Fields ─────────────────────────────────
            ...conflictingFields.map((field) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildFieldComparison(theme, field),
                )),

            const SizedBox(height: 16),

            // ─── Action Buttons ─────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      onResolved('local');
                      Navigator.of(context).pop();
                    },
                    child: const Text('Keep Mine'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      onResolved('server');
                      Navigator.of(context).pop();
                    },
                    child: const Text('Accept Server'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldComparison(ThemeData theme, String field) {
    final localValue = localData[field]?.toString() ?? 'N/A';
    final serverValue = serverData[field]?.toString() ?? 'N/A';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.syncConflict.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppTheme.syncConflict,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your version',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      localValue,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.compare_arrows,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Server version',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      serverValue,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.end,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
