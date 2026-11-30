import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import '../support/test_database.dart';

BudgetsCompanion _budget(
  String categoryId, {
  String month = '2026-11',
  int limitAmount = 800000,
}) => BudgetsCompanion.insert(
  month: month,
  categoryId: categoryId,
  limitAmount: limitAmount,
);

void main() {
  late MonniDatabase db;
  late CategoryRow food;

  setUp(() async {
    db = openTestDatabase();
    food = await insertCategory(db);
  });

  test('inserts and reads a budget', () async {
    final row = await db.into(db.budgets).insertReturning(_budget(food.id));

    expect(await db.select(db.budgets).getSingle(), row);
    expect(row.month, '2026-11');
    expect(row.limitAmount, 800000);
  });

  test('only one live budget per month and category', () async {
    await db.into(db.budgets).insert(_budget(food.id));

    await expectLater(
      db.into(db.budgets).insert(_budget(food.id, limitAmount: 900000)),
      throwsConstraint('UNIQUE'),
    );
  });

  test('a soft-deleted budget frees its month and category', () async {
    final old = await db.into(db.budgets).insertReturning(_budget(food.id));
    await softDelete(db, db.budgets, old.id);

    await db.into(db.budgets).insert(_budget(food.id, limitAmount: 900000));

    expect(await db.select(db.budgets).get(), hasLength(2));
  });

  test('other months and other categories are independent', () async {
    final transport = await insertCategory(db, name: 'Transporte');

    await db.into(db.budgets).insert(_budget(food.id));
    await db.into(db.budgets).insert(_budget(food.id, month: '2026-12'));
    await db.into(db.budgets).insert(_budget(transport.id));

    expect(await db.select(db.budgets).get(), hasLength(3));
  });

  test('rejects a limit of zero or negative', () async {
    for (final limit in [0, -1]) {
      await expectLater(
        db.into(db.budgets).insert(_budget(food.id, limitAmount: limit)),
        throwsConstraint('CHECK'),
        reason: '$limit',
      );
    }
  });

  test('rejects a month that is not YYYY-MM or an unknown category', () async {
    await expectLater(
      db.into(db.budgets).insert(_budget(food.id, month: '2026-00')),
      throwsConstraint('CHECK'),
    );
    await expectLater(
      db.into(db.budgets).insert(_budget('missing')),
      throwsConstraint('FOREIGN KEY'),
    );
  });
}
