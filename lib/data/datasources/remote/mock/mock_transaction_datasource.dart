import 'dart:convert';
import 'dart:math';

import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

/// Mock remote data source for transactions.
///
/// [Interview note — "Swap the data source" demonstration]:
/// This mock and the Firestore implementation share the same method signatures.
/// The DI container selects which one to inject based on the environment:
/// - `dev` environment → MockTransactionDatasource
/// - `prod` environment → FirebaseTransactionDatasource
///
/// In an interview: "We can swap from mock to Firestore by changing one
/// DI registration. No business logic, no UI code, no repository code changes."
@Named('mock')
@lazySingleton
class MockTransactionDatasource {
  final _random = Random(42); // Fixed seed for reproducibility
  final _uuid = const Uuid();

  /// In-memory "server" state — simulates a remote database.
  final Map<String, Map<String, dynamic>> _serverStore = {};

  /// Server version tracker per entity.
  final Map<String, int> _serverVersions = {};

  /// Processed idempotency keys — prevents double-processing.
  /// [Interview note]: This is the server-side dedupe mechanism.
  /// In production, this would be a Redis SET with a TTL, or a
  /// database table with a unique constraint on the idempotency key.
  final Set<String> _processedIdempotencyKeys = {};

  MockTransactionDatasource() {
    _seedData();
  }

  /// Seed with 100+ mock transactions for pagination testing.
  void _seedData() {
    final categories = [
      'food',
      'transport',
      'entertainment',
      'utilities',
      'shopping',
      'salary',
      'transfer',
      'general',
    ];
    final counterparties = [
      'Uber',
      'Netflix',
      'Spotify',
      'Amazon',
      'Jumia',
      'MTN',
      'DSTV',
      'Shell',
      'Shoprite',
      'KFC',
      'Bolt',
      'Kuda Bank',
      'Paystack',
      'Flutterwave',
      'PiggyVest',
    ];
    final descriptions = [
      'Ride to work',
      'Monthly subscription',
      'Grocery shopping',
      'Electricity bill',
      'Online purchase',
      'Salary credit',
      'Money transfer',
      'Restaurant bill',
      'Fuel purchase',
      'Weekly savings',
      'Insurance premium',
      'Phone top-up',
    ];

    for (var i = 0; i < 120; i++) {
      final id = _uuid.v4();
      final isCredit = _random.nextDouble() > 0.6;
      final amount = (_random.nextDouble() * 50000 + 100).roundToDouble();
      final daysAgo = _random.nextInt(90);
      final createdAt = DateTime.now().subtract(
        Duration(days: daysAgo, hours: _random.nextInt(24)),
      );

      _serverStore[id] = {
        'id': id,
        'amount': amount,
        'currency': 'NGN',
        'type': isCredit ? 'credit' : 'debit',
        'status': 'completed',
        'description': descriptions[_random.nextInt(descriptions.length)],
        'note': '',
        'tags': <String>[],
        'counterparty': counterparties[_random.nextInt(counterparties.length)],
        'category': categories[_random.nextInt(categories.length)],
        'created_at': createdAt.toIso8601String(),
        'updated_at': createdAt.toIso8601String(),
        'sync_status': 'synced',
        'server_version': 1,
        'wallet_id': 'wallet_001',
      };
      _serverVersions[id] = 1;
    }
  }

  /// Simulate fetching transactions with latency.
  Future<List<Map<String, dynamic>>> getTransactions({
    String? cursor,
    int limit = 30,
  }) async {
    // Simulate 300-800ms network latency
    await Future.delayed(Duration(milliseconds: 300 + _random.nextInt(500)));

    final allTx = _serverStore.values.toList()
      ..sort(
        (a, b) => DateTime.parse(
          b['created_at'] as String,
        ).compareTo(DateTime.parse(a['created_at'] as String)),
      );

    var startIndex = 0;
    if (cursor != null) {
      startIndex = allTx.indexWhere((tx) => tx['id'] == cursor);
      if (startIndex == -1) startIndex = 0;
      startIndex += 1; // Start after the cursor
    }

    final endIndex = (startIndex + limit).clamp(0, allTx.length);
    return allTx.sublist(startIndex, endIndex);
  }

  /// Simulate syncing a transaction to the server.
  ///
  /// Returns a map with:
  /// - `success`: true if synced, false if conflict or error.
  /// - `conflict`: true if server version mismatch.
  /// - `server_version`: current server data if conflict.
  Future<Map<String, dynamic>> syncTransaction({
    required String entityId,
    required String mutationType,
    required Map<String, dynamic> payload,
    required int lastKnownServerVersion,
    required String idempotencyKey,
  }) async {
    // Simulate network latency
    await Future.delayed(Duration(milliseconds: 200 + _random.nextInt(300)));

    // ── Idempotency check ──────────────────────────────────────────────
    if (_processedIdempotencyKeys.contains(idempotencyKey)) {
      // Already processed — return existing result (safe to retry)
      return {
        'success': true,
        'conflict': false,
        'data': _serverStore[entityId],
        'message': 'Idempotency: already processed',
      };
    }

    // ── Simulate occasional conflict ───────────────────────────────────
    // 15% chance of a server-side modification for existing entities
    final currentServerVersion = _serverVersions[entityId] ?? 0;
    if (mutationType == 'update' &&
        lastKnownServerVersion < currentServerVersion) {
      return {
        'success': false,
        'conflict': true,
        'server_data': _serverStore[entityId],
        'server_version': currentServerVersion,
        'message':
            'Version conflict: expected $lastKnownServerVersion, '
            'server has $currentServerVersion',
      };
    }

    // ── Simulate random server-side modification ───────────────────────
    // This creates the conflict scenario for demo purposes
    if (_random.nextDouble() < 0.15 && mutationType == 'update') {
      // Server modified the record (e.g., webhook changed status)
      final serverData = Map<String, dynamic>.from(
        _serverStore[entityId] ?? payload,
      );
      serverData['status'] = 'completed'; // Webhook update
      serverData['server_version'] = currentServerVersion + 1;
      serverData['updated_at'] = DateTime.now().toIso8601String();
      _serverStore[entityId] = serverData;
      _serverVersions[entityId] = currentServerVersion + 1;

      return {
        'success': false,
        'conflict': true,
        'server_data': serverData,
        'server_version': currentServerVersion + 1,
        'message': 'Simulated webhook conflict',
      };
    }

    // ── Success: apply the mutation ────────────────────────────────────
    final newVersion = currentServerVersion + 1;
    payload['server_version'] = newVersion;
    payload['updated_at'] = DateTime.now().toIso8601String();
    _serverStore[entityId] = payload;
    _serverVersions[entityId] = newVersion;
    _processedIdempotencyKeys.add(idempotencyKey);

    return {
      'success': true,
      'conflict': false,
      'data': payload,
      'server_version': newVersion,
    };
  }

  /// Get a single transaction by ID.
  Future<Map<String, dynamic>?> getTransactionById(String id) async {
    await Future.delayed(Duration(milliseconds: 100 + _random.nextInt(200)));
    return _serverStore[id];
  }

  /// Get all transactions as raw JSON string (for Isolate parsing demo).
  Future<String> getTransactionsAsJson() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return json.encode(_serverStore.values.toList());
  }
}
