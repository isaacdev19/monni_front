import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import '../support/test_database.dart';

void main() {
  test('foreign keys are on', () async {
    final db = openTestDatabase();

    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(row.data.values.single, 1);
  });

  test('schema version is 1', () {
    expect(openTestDatabase().schemaVersion, 1);
  });

  test('new rows get a UUID v7 id and UTC timestamps', () async {
    final db = openTestDatabase();
    final before = DateTime.now().toUtc();

    final a = await insertCategory(db);
    final b = await insertCategory(db, name: 'Transporte');

    final uuidV7 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(a.id, matches(uuidV7));
    expect(b.id, matches(uuidV7));
    expect(a.id, isNot(b.id));
    for (final stamp in [a.createdAt, a.updatedAt]) {
      expect(stamp.isUtc, isTrue);
      expect(
        stamp.isBefore(before.subtract(const Duration(seconds: 1))),
        isFalse,
      );
    }
    expect(a.deletedAt, isNull);
  });

  group('UtcMillisConverter', () {
    const converter = UtcMillisConverter();

    test('keeps milliseconds and returns UTC', () {
      final local = DateTime(2026, 11, 30, 21, 15, 30, 123);

      final stored = converter.toSql(local);
      final read = converter.fromSql(stored);

      expect(stored, local.millisecondsSinceEpoch);
      expect(read.isUtc, isTrue);
      expect(read, local.toUtc());
      expect(read.millisecond, 123);
    });
  });
}
