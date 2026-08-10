import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Isolate-based heavy work offloader for JSON parsing and balance computation.
///
/// [Interview note — Performance]:
/// `compute()` (which wraps `Isolate.run`) moves CPU-bound work off the
/// main (UI) isolate to avoid jank. However, there is a cost:
///
/// 1. **Spawning overhead**: Creating an isolate takes ~2-5 ms on modern
///    devices. For payloads under ~50 KB, this overhead exceeds the time
///    saved by parallelism — you'd actually be *slower* with an isolate.
///
/// 2. **Serialization cost**: Data passed to/from isolates is copied
///    (message passing), not shared. Large objects get deep-copied, which
///    itself can cause jank if done on the main isolate before the handoff.
///    For very large payloads, consider using `TransferableTypedData` or
///    reading from a file path (string) inside the isolate.
///
/// 3. **No Flutter bindings**: The spawned isolate has no access to
///    `WidgetsBinding`, platform channels, or the render tree. Pure Dart
///    computation only.
///
/// The toggles in Settings let us demonstrate this trade-off live:
/// - Small dataset (~30 items): main isolate is faster (no spawn overhead).
/// - Large dataset (~1000+ items): isolate wins, main isolate jank is visible.
class IsolateParser {
  /// Parse a JSON string containing a list of transaction maps.
  ///
  /// When [useIsolate] is true, parsing runs in a separate isolate.
  /// When false, it runs on the main isolate (for perf comparison).
  static Future<List<Map<String, dynamic>>> parseTransactionJson(
    String jsonString, {
    bool useIsolate = true,
  }) async {
    if (useIsolate) {
      return compute(_parseJson, jsonString);
    } else {
      return _parseJson(jsonString);
    }
  }

  /// Recompute wallet balance from a list of transaction amounts.
  ///
  /// This simulates a "heavy" client-side computation. In a real fintech
  /// app, the server would be authoritative for balance, but we might
  /// need a client-side check for offline display or audit.
  static Future<double> computeBalance(
    List<Map<String, dynamic>> transactions, {
    bool useIsolate = true,
  }) async {
    if (useIsolate) {
      return compute(_computeBalanceFromList, transactions);
    } else {
      return _computeBalanceFromList(transactions);
    }
  }

  // ─── Top-level / static functions (required for compute()) ──────────

  static List<Map<String, dynamic>> _parseJson(String jsonString) {
    final decoded = json.decode(jsonString);
    if (decoded is List) {
      return decoded.cast<Map<String, dynamic>>();
    }
    throw const FormatException('Expected a JSON array of transactions');
  }

  static double _computeBalanceFromList(
    List<Map<String, dynamic>> transactions,
  ) {
    // Simulate heavier computation with running total + validation
    var balance = 0.0;
    for (final tx in transactions) {
      final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
      final status = tx['status'] as String?;
      // Only count completed transactions in balance
      if (status == 'completed') {
        final type = tx['type'] as String?;
        if (type == 'credit') {
          balance += amount;
        } else if (type == 'debit') {
          balance -= amount;
        }
      }
    }
    return balance;
  }
}
