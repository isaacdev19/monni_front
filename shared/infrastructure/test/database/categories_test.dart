import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import '../support/test_database.dart';

void main() {
  test('inserts and reads a category with its defaults', () async {
    final db = openTestDatabase();

    final row = await insertCategory(db, kind: EntryKind.income);
    final read = await db.select(db.categories).getSingle();

    expect(read, row);
    expect(read.kind, EntryKind.income);
    expect(read.sortOrder, 0);
    expect(read.isArchived, isFalse);
    expect(read.deletedAt, isNull);
  });

  test('kind is stored as text and round trips', () async {
    final db = openTestDatabase();
    for (final kind in EntryKind.values) {
      await insertCategory(db, kind: kind, name: kind.name);
    }

    final raw = await db
        .customSelect('SELECT kind FROM categories ORDER BY kind')
        .get();
    final rows = await db.select(db.categories).get();

    expect(raw.map((r) => r.read<String>('kind')), ['expense', 'income']);
    expect(rows.map((r) => r.kind).toSet(), EntryKind.values.toSet());
  });

  test('rejects an unknown kind written with raw SQL', () async {
    final db = openTestDatabase();

    await expectLater(
      db.customStatement(
        'INSERT INTO categories (id, name, kind, icon, created_at, updated_at) '
        "VALUES ('x', 'Otro', 'transfer', 'cart', 0, 0)",
      ),
      throwsConstraint('CHECK'),
    );
  });

  test('rejects an empty name or icon', () async {
    final db = openTestDatabase();

    await expectLater(
      db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              name: '',
              kind: EntryKind.expense,
              icon: 'cart',
            ),
          ),
      throwsConstraint('CHECK'),
    );
    await expectLater(
      db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              name: 'Mercado',
              kind: EntryKind.expense,
              icon: '',
            ),
          ),
      throwsConstraint('CHECK'),
    );
  });

  test('soft delete keeps the row with deletedAt', () async {
    final db = openTestDatabase();
    final row = await insertCategory(db);

    await softDelete(db, db.categories, row.id);
    final read = await db.select(db.categories).getSingle();

    expect(read.id, row.id);
    expect(read.deletedAt, isNotNull);
    expect(read.deletedAt!.isUtc, isTrue);
  });
}
