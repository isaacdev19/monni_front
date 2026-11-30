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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      throw StateError('No migration from schema $from to $to.');
    },
    beforeOpen: (details) async {
      // SQLite keeps foreign keys off unless every connection turns them on.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
