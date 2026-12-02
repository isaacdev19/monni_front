import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/columns.dart';
import 'package:infrastructure/src/database/tables/budgets.dart';
import 'package:infrastructure/src/database/tables/categories.dart';
import 'package:infrastructure/src/database/tables/recurring_items.dart';
import 'package:infrastructure/src/database/tables/transactions.dart';
import 'package:infrastructure/src/database/utc_millis_converter.dart';

part 'monni_database.g.dart';

/// The app's local database: categories, transactions, recurring items and
/// budgets.
///
/// Open it with `MonniDatabase(openMonniConnection())`; tests pass an
/// in-memory executor.
@DriftDatabase(tables: [Categories, Transactions, RecurringItems, Budgets])
class MonniDatabase extends _$MonniDatabase {
  /// Creates the database on top of [executor].
  MonniDatabase(super.executor);

  /// Bump it with every schema change and run
  /// `dart run drift_dev make-migrations` in `shared/infrastructure`.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (to > schemaVersion) {
        throw StateError('No migration from schema $from to $to.');
      }
      if (from < 2) await _addRecurringPaymentIndex(m);
    },
    beforeOpen: (details) async {
      // SQLite keeps foreign keys off unless every connection turns them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// v2: one live payment per recurring item and month. Duplicates that
  /// may exist are soft deleted first, keeping the oldest, so the index can
  /// be created.
  Future<void> _addRecurringPaymentIndex(Migrator m) async {
    await customStatement('''
      UPDATE transactions
        SET deleted_at = updated_at
        WHERE deleted_at IS NULL
          AND recurring_item_id IS NOT NULL
          AND EXISTS (
            SELECT 1 FROM transactions AS older
            WHERE older.deleted_at IS NULL
              AND older.recurring_item_id = transactions.recurring_item_id
              AND substr(older.date, 1, 7) = substr(transactions.date, 1, 7)
              AND (older.created_at < transactions.created_at
                OR (older.created_at = transactions.created_at
                  AND older.id < transactions.id))
          );
    ''');
    await m.createIndex(transactionsRecurringMonth);
  }
}
