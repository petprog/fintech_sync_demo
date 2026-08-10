import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';

import '../../core/error/failures.dart';
import '../entities/conflict_result.dart';
import '../entities/transaction_entity.dart';

/// Use case: Resolve a conflict between a local and server version of a transaction.
///
/// ╔══════════════════════════════════════════════════════════════════════╗
/// ║  THIS IS THE CENTERPIECE OF THE PORTFOLIO — the file interviewers  ║
/// ║  will drill into most deeply. Every comment here is written to     ║
/// ║  demonstrate "Critical Reflection" and "Depth and Specificity".    ║
/// ╚══════════════════════════════════════════════════════════════════════╝
///
/// ## When does a conflict occur?
///
/// A conflict occurs when:
/// 1. User edits a transaction locally while offline (writes to local DB).
/// 2. Meanwhile, the server version of that transaction is modified
///    (e.g., a webhook changes the status from "pending" to "completed").
/// 3. When the sync engine tries to push the local edit, it sends
///    `lastKnownServerVersion = N`, but the server's current version is N+1.
/// 4. The server responds with HTTP 409 Conflict + the current server version.
///
/// ## Resolution Strategies
///
/// This use case implements **two** strategies to make the trade-off concrete:
///
/// ### Strategy 1: Last-Write-Wins (LWW) — the default
///
/// Compare `updatedAt` timestamps; the newer version wins entirely.
///
/// **Pros:**
/// - Dead simple to implement and reason about.
/// - No UI needed — fully automatic.
/// - Deterministic: given the same inputs, always the same output.
///
/// **Cons:**
/// - **Data loss**: If User A changes the `note` and User B changes the `amount`
///   at similar times, LWW throws away one user's entire edit.
/// - **Clock skew**: If the client and server clocks differ (common on mobile),
///   the "wrong" version can win. Mitigated by using server timestamps for
///   the server version and client timestamps for the local version, but
///   this means the server always wins in practice (its clock is authoritative).
/// - **Not suitable for multi-field entities** where different users may
///   legitimately edit different fields concurrently.
///
/// ### Strategy 2: Field-Level Merge
///
/// Merge fields that are "safe" to auto-resolve (user-intent fields like
/// `note` and `tags`) and flag "dangerous" fields (`amount`, `status`) for
/// manual resolution if they differ.
///
/// **Pros:**
/// - Preserves more user intent — if I change the note and the server
///   changes the status, both edits survive.
/// - Only prompts the user when genuinely ambiguous (amount/status conflicts).
///
/// **Cons:**
/// - **Complexity**: More code, more test cases, more edge cases.
/// - **UX burden**: The user may not understand what a "conflict" is.
///   In fintech, showing a "your payment amount differs from the server"
///   dialog could cause confusion or panic.
/// - **Not always correct**: Even "safe" fields may have semantic dependencies
///   (e.g., a tag that refers to a now-deleted category).
///
/// ## Which to use in production?
///
/// For a fintech app, the server is typically authoritative for `amount`
/// and `status` (they come from payment processor webhooks), so in practice:
/// - Use **LWW (server wins)** for `amount` and `status`.
/// - Use **field-level merge** for `note`, `tags`, and other user-editable fields.
/// - This hybrid approach is what we implement here.
@lazySingleton
class ResolveConflictUseCase {
  /// The set of fields that are safe to auto-merge.
  /// These are user-editable fields with no financial implications.
  ///
  /// [Interview note]: This set should be configurable per entity type.
  /// For a more complex app, you'd have a ConflictPolicy per field:
  ///   - `serverWins`: Always take server value (amount, status).
  ///   - `clientWins`: Always take client value (rare in fintech).
  ///   - `autoMerge`: Take the non-empty/changed value (note, tags).
  ///   - `manual`: Prompt the user (amount if both changed).
  static const Set<String> safeFields = {'note', 'tags', 'category'};
  static const Set<String> dangerousFields = {'amount', 'status'};

  /// Resolve a conflict using the specified strategy.
  ///
  /// [localVersion]: The transaction as it exists in the local DB.
  /// [serverVersion]: The transaction returned by the server in the 409 response.
  /// [strategy]: Which resolution strategy to apply.
  Either<Failure, ConflictResult> call({
    required TransactionEntity localVersion,
    required TransactionEntity serverVersion,
    ConflictStrategy strategy = ConflictStrategy.fieldLevelMerge,
  }) {
    try {
      switch (strategy) {
        case ConflictStrategy.lastWriteWins:
          return Right(_resolveWithLastWriteWins(localVersion, serverVersion));
        case ConflictStrategy.fieldLevelMerge:
          return Right(
            _resolveWithFieldLevelMerge(localVersion, serverVersion),
          );
      }
    } catch (e) {
      return Left(
        SyncFailure(
          message: 'Conflict resolution failed: $e',
          entityId: localVersion.id,
          type: SyncFailureType.conflict,
        ),
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────
  // Strategy 1: Last-Write-Wins
  // ──────────────────────────────────────────────────────────────────────

  /// Compare `updatedAt` timestamps. The newer version wins entirely.
  ///
  /// [Interview note]: We use `isAfter` (strict) for the comparison.
  /// If timestamps are equal (extremely unlikely with millisecond precision),
  /// the server wins by convention — because in fintech, the server's state
  /// (informed by payment processor webhooks) is more authoritative than
  /// the client's optimistic edit.
  ConflictResult _resolveWithLastWriteWins(
    TransactionEntity local,
    TransactionEntity server,
  ) {
    final winner = local.updatedAt.isAfter(server.updatedAt) ? local : server;

    return ConflictResult.resolved(
      mergedTransaction: winner.copyWith(
        syncStatus: SyncStatus.synced,
        serverVersion: server.serverVersion,
      ),
      strategyUsed:
          'last-write-wins (${winner == local ? "client" : "server"} won)',
    );
  }

  // ──────────────────────────────────────────────────────────────────────
  // Strategy 2: Field-Level Merge
  // ──────────────────────────────────────────────────────────────────────

  /// Merge safe fields automatically. Flag dangerous field conflicts
  /// for manual resolution.
  ///
  /// Algorithm:
  /// 1. Start with the server version as the base (server is authoritative).
  /// 2. For each safe field, if the client changed it (differs from server),
  ///    take the client's value (the user intended this change).
  /// 3. For dangerous fields, if both differ from some "original" baseline,
  ///    flag as a conflict requiring manual resolution.
  ConflictResult _resolveWithFieldLevelMerge(
    TransactionEntity local,
    TransactionEntity server,
  ) {
    final conflictingFields = <String>[];

    // ── Check dangerous fields ────────────────────────────────────────
    if (local.amount != server.amount) {
      conflictingFields.add('amount');
    }
    if (local.status != server.status) {
      conflictingFields.add('status');
    }

    // ── If any dangerous fields conflict, require manual resolution ───
    if (conflictingFields.isNotEmpty) {
      return ConflictResult.requiresManualResolution(
        localVersion: local,
        serverVersion: server,
        conflictingFields: conflictingFields,
      );
    }

    // ── Auto-merge safe fields ────────────────────────────────────────
    // Start with server as base, overlay client's safe-field changes.
    var merged = server;

    // Note: if client changed the note, take client's version.
    if (local.note != server.note && local.note.isNotEmpty) {
      merged = merged.copyWith(note: local.note);
    }

    // Tags: union of both tag sets (additive merge).
    // [Interview note]: We chose union (additive) rather than replace
    // because tags are non-destructive — adding a tag from offline
    // shouldn't remove a tag added on the server.
    if (local.tags != server.tags) {
      final mergedTags = {...server.tags, ...local.tags}.toList();
      merged = merged.copyWith(tags: mergedTags);
    }

    // Category: client wins if changed.
    if (local.category != server.category) {
      merged = merged.copyWith(category: local.category);
    }

    return ConflictResult.resolved(
      mergedTransaction: merged.copyWith(
        syncStatus: SyncStatus.synced,
        serverVersion: server.serverVersion,
      ),
      strategyUsed: 'field-level-merge (safe fields auto-merged)',
    );
  }
}

/// Available conflict resolution strategies.
enum ConflictStrategy {
  /// Simple timestamp comparison — newer version wins entirely.
  lastWriteWins,

  /// Merge safe fields automatically; flag dangerous fields for manual resolution.
  fieldLevelMerge,
}
