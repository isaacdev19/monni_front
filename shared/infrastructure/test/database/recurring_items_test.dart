import 'package:core/core.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import '../support/test_database.dart';

RecurringItemsCompanion _item(
  String categoryId, {
  int amount = 1200000,
  int dayOfMonth = 5,
  String startMonth = '2026-01',
  String? endMonth,
}) => RecurringItemsCompanion.insert(
  name: 'Arriendo',
  kind: EntryKind.expense,
  amount: amount,
  categoryId: categoryId,
  dayOfMonth: dayOfMonth,
  startMonth: startMonth,
  endMonth: Value(endMonth),
);

void main() {
  late MonniDatabase db;
  late CategoryRow category;

  setUp(() async {
    db = openTestDatabase();
    category = await insertCategory(db);
  });

  test('inserts with no end month and active by default', () async {
    final row = await db
        .into(db.recurringItems)
        .insertReturning(_item(category.id));

    expect(row.endMonth, isNull);
    expect(row.isActive, isTrue);
    expect(row.kind, EntryKind.expense);
    expect(row.deletedAt, isNull);
  });

  test('day of month goes from 1 to 31', () async {
    for (final day in [0, 32]) {
      await expectLater(
        db.into(db.recurringItems).insert(_item(category.id, dayOfMonth: day)),
        throwsConstraint('CHECK'),
        reason: '$day',
      );
    }
    for (final day in [1, 31]) {
      await db
          .into(db.recurringItems)
          .insert(_item(category.id, dayOfMonth: day));
    }
  });

  test('rejects a month that is not YYYY-MM', () async {
    for (final month in ['2026-13', '2026-1', '2026-01-01', 'enero']) {
      await expectLater(
        db
            .into(db.recurringItems)
            .insert(_item(category.id, startMonth: month)),
        throwsConstraint('CHECK'),
        reason: month,
      );
    }
  });

  test('end month can be null or from the start month on', () async {
    await db
        .into(db.recurringItems)
        .insert(_item(category.id, startMonth: '2026-03', endMonth: '2026-03'));
    await db
        .into(db.recurringItems)
        .insert(_item(category.id, startMonth: '2026-03', endMonth: '2027-01'));

    await expectLater(
      db
          .into(db.recurringItems)
          .insert(
            _item(category.id, startMonth: '2026-03', endMonth: '2026-02'),
          ),
      throwsConstraint('CHECK'),
    );
  });

  test('rejects an amount of zero or negative', () async {
    for (final amount in [0, -5000]) {
      await expectLater(
        db.into(db.recurringItems).insert(_item(category.id, amount: amount)),
        throwsConstraint('CHECK'),
        reason: '$amount',
      );
    }
  });

  test('rejects an unknown category', () async {
    await expectLater(
      db.into(db.recurringItems).insert(_item('missing')),
      throwsConstraint('FOREIGN KEY'),
    );
  });
}
