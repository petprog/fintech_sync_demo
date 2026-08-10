import 'package:drift/drift.dart';

/// Drift table for transactions (Tier 2 storage — structured, queryable).
///
/// [Interview note]: We use Drift (SQLite) for transactions because:
/// - We need complex queries (pagination, filtering by status, date ranges).
/// - We need ACID transactions (atomic write of transaction + sync queue entry).
/// - We need reactive streams (UI updates when data changes).
/// - We need indices for performance on large datasets.
///
/// Hive CE would be simpler but can't do joins, complex queries, or atomic
/// multi-table operations. Secure Storage is for secrets only.
class TransactionItems extends Table {
  TextColumn get id => text()();
  RealColumn get amount => real()();
  TextColumn get currency => text().withDefault(const Constant('NGN'))();
  TextColumn get type => text()(); // 'credit' or 'debit'
  TextColumn get status =>
      text()(); // 'pending', 'completed', 'failed', 'refunded'
  TextColumn get description => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get tags =>
      text().withDefault(const Constant('[]'))(); // JSON array
  TextColumn get counterparty => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('general'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();
  TextColumn get walletId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift table for the sync queue (Outbox pattern).
///
/// [Interview note]: This is the "outbox" table. Every local mutation
/// (create/update) writes both the entity and a queue entry in a single
/// Drift transaction. The SyncEngine reads this table to push changes.
class SyncQueueItems extends Table {
  IntColumn get localSequence => integer().autoIncrement()();
  TextColumn get entityId => text()();
  TextColumn get entityType => text()();
  TextColumn get mutationType => text()(); // 'create' or 'update'
  TextColumn get payload => text()(); // JSON-encoded entity
  IntColumn get lastKnownServerVersion => integer()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
}

/// Drift table for wallets.
class WalletItems extends Table {
  TextColumn get id => text()();
  RealColumn get balance => real()();
  TextColumn get currency => text().withDefault(const Constant('NGN'))();
  TextColumn get userId => text()();
  DateTimeColumn get lastUpdated => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
