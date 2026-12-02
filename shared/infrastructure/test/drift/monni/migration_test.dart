import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;

/// Checks the Dart tables against the exported schemas in
/// `drift_schemas/monni/`. Fails when a table changes without bumping
/// `schemaVersion` and running `dart run drift_dev make-migrations`.
///
/// Add an upgrade test here for every new version.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('the Dart tables match the latest exported schema', () async {
    // Created from the Dart tables (onCreate), then compared with the
    // exported JSON of the same version.
    final db = MonniDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);
  });

  test('v1 → v2: duplicate payments of an item in a month keep the oldest, '
      'and the unique index exists', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    await old.customStatement('''
      INSERT INTO categories (id, created_at, updated_at, name, kind, icon,
          sort_order, is_archived)
        VALUES ('home', 1, 1, 'Hogar', 'expense', 'house', 0, 0);
      ''');
    await old.customStatement('''
      INSERT INTO recurring_items (id, created_at, updated_at, name, kind,
          amount, category_id, day_of_month, start_month, is_active)
        VALUES ('rent', 1, 1, 'Arriendo', 'expense', 100, 'home', 5,
          '2026-11', 1);
      ''');
    Future<void> payment(
      String id,
      String date,
      int createdAt, {
      int? deletedAt,
    }) => old.customStatement('''
      INSERT INTO transactions (id, created_at, updated_at, deleted_at, kind,
          amount, category_id, date, is_fixed, recurring_item_id)
        VALUES ('$id', $createdAt, $createdAt, ${deletedAt ?? 'NULL'},
          'expense', 100, 'home', '$date', 1, 'rent');
      ''');
    await payment('first', '2026-11-03', 10);
    await payment('second', '2026-11-04', 20);
    await payment('third', '2026-11-30', 30);
    await payment('gone', '2026-11-01', 5, deletedAt: 6);
    await payment('december', '2026-12-05', 40);
    await old.close();

    final db = MonniDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 2);

    final rows = await db.select(db.transactions).get();
    final live = {
      for (final row in rows)
        if (row.deletedAt == null) row.id,
    };
    expect(live, {'first', 'december'});
    final second = rows.singleWhere((r) => r.id == 'second');
    expect(second.deletedAt, second.updatedAt);

    // A second live payment of November is refused from now on.
    await expectLater(
      db.customStatement('''
        INSERT INTO transactions (id, created_at, updated_at, kind, amount,
            category_id, date, is_fixed, recurring_item_id)
          VALUES ('again', 50, 50, 'expense', 100, 'home', '2026-11-20', 1,
            'rent');
        '''),
      throwsA(isA<SqliteException>()),
    );
  });
}
