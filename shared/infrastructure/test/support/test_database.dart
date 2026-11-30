import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

/// A fresh in-memory database, closed after the test.
MonniDatabase openTestDatabase() {
  final db = MonniDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  return db;
}

/// Matches the error SQLite raises when a [constraint] fails:
/// `CHECK`, `FOREIGN KEY`, `UNIQUE` or `NOT NULL`.
Matcher throwsConstraint(String constraint) => throwsA(
  predicate(
    (Object e) => e.toString().contains('$constraint constraint failed'),
    '$constraint constraint failure',
  ),
);

/// Inserts a category and returns it.
Future<CategoryRow> insertCategory(
  MonniDatabase db, {
  EntryKind kind = EntryKind.expense,
  String name = 'Mercado',
}) => db
    .into(db.categories)
    .insertReturning(
      CategoriesCompanion.insert(name: name, kind: kind, icon: 'cart'),
    );

/// Inserts a recurring item and returns it.
Future<RecurringItemRow> insertRecurringItem(
  MonniDatabase db, {
  required String categoryId,
}) => db
    .into(db.recurringItems)
    .insertReturning(
      RecurringItemsCompanion.insert(
        name: 'Arriendo',
        kind: EntryKind.expense,
        amount: 1200000,
        categoryId: categoryId,
        dayOfMonth: 5,
        startMonth: '2026-01',
      ),
    );

/// Soft deletes the row [id] of [table].
Future<void> softDelete<T extends Table, R>(
  MonniDatabase db,
  TableInfo<T, R> table,
  String id,
) => db.customUpdate(
  'UPDATE ${table.actualTableName} SET deleted_at = ? WHERE id = ?',
  variables: [Variable.withInt(1764000000000), Variable.withString(id)],
  updates: {table},
);
