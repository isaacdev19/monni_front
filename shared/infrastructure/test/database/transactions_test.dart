import 'package:core/core.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import '../support/test_database.dart';

TransactionsCompanion _transaction(
  String categoryId, {
  int amount = 45000,
  String date = '2026-11-30',
  String? recurringItemId,
}) => TransactionsCompanion.insert(
  kind: EntryKind.expense,
  amount: amount,
  categoryId: categoryId,
  date: date,
  recurringItemId: Value(recurringItemId),
);

void main() {
  late MonniDatabase db;
  late CategoryRow category;

  setUp(() async {
    db = openTestDatabase();
    category = await insertCategory(db);
  });

  test('inserts with its nullable fields as null', () async {
    final row = await db
        .into(db.transactions)
        .insertReturning(_transaction(category.id));
    final read = await db.select(db.transactions).getSingle();

    expect(read, row);
    expect(read.kind, EntryKind.expense);
    expect(read.amount, 45000);
    expect(read.date, '2026-11-30');
    expect(read.note, isNull);
    expect(read.recurringItemId, isNull);
    expect(read.isFixed, isFalse);
    expect(read.deletedAt, isNull);
  });

  test('keeps a note and a recurring item', () async {
    final item = await insertRecurringItem(db, categoryId: category.id);

    final row = await db
        .into(db.transactions)
        .insertReturning(
          _transaction(
            category.id,
            recurringItemId: item.id,
          ).copyWith(note: const Value('Pago de noviembre')),
        );

    expect(row.note, 'Pago de noviembre');
    expect(row.recurringItemId, item.id);
  });

  test('rejects an amount of zero, negative or above the limit', () async {
    for (final amount in [0, -1, Money.maxPesos + 1]) {
      await expectLater(
        db
            .into(db.transactions)
            .insert(_transaction(category.id, amount: amount)),
        throwsConstraint('CHECK'),
        reason: '$amount',
      );
    }
    await db
        .into(db.transactions)
        .insert(_transaction(category.id, amount: Money.maxPesos));
  });

  test('rejects a date that is not a real YYYY-MM-DD day', () async {
    for (final date in ['2026-02-30', '2026-1-5', '2026-13-01', '30/11/2026']) {
      await expectLater(
        db.into(db.transactions).insert(_transaction(category.id, date: date)),
        throwsConstraint('CHECK'),
        reason: date,
      );
    }
    await db
        .into(db.transactions)
        .insert(_transaction(category.id, date: '2028-02-29'));
  });

  test('rejects an unknown category or recurring item', () async {
    await expectLater(
      db.into(db.transactions).insert(_transaction('missing')),
      throwsConstraint('FOREIGN KEY'),
    );
    await expectLater(
      db
          .into(db.transactions)
          .insert(_transaction(category.id, recurringItemId: 'missing')),
      throwsConstraint('FOREIGN KEY'),
    );
  });

  test('may point to a soft-deleted category', () async {
    await softDelete(db, db.categories, category.id);

    await db.into(db.transactions).insert(_transaction(category.id));

    expect(await db.select(db.transactions).get(), hasLength(1));
  });

  test('soft delete keeps the row with deletedAt', () async {
    final row = await db
        .into(db.transactions)
        .insertReturning(_transaction(category.id));

    await softDelete(db, db.transactions, row.id);
    final read = await db.select(db.transactions).getSingle();

    expect(read.deletedAt, isNotNull);
  });

  group('one live payment per recurring item and month', () {
    late RecurringItemRow item;

    setUp(() async {
      item = await insertRecurringItem(db, categoryId: category.id);
    });

    test('a second live payment in the same month is refused', () async {
      await db
          .into(db.transactions)
          .insert(
            _transaction(
              category.id,
              date: '2026-11-03',
              recurringItemId: item.id,
            ),
          );

      await expectLater(
        db
            .into(db.transactions)
            .insert(
              _transaction(
                category.id,
                date: '2026-11-29',
                recurringItemId: item.id,
              ),
            ),
        throwsConstraint('UNIQUE'),
      );
    });

    test('another month, another item or no item is fine', () async {
      final other = await insertRecurringItem(db, categoryId: category.id);
      for (final (date, itemId) in [
        ('2026-11-03', item.id),
        ('2026-12-03', item.id),
        ('2026-11-03', other.id),
        ('2026-11-03', null),
        ('2026-11-04', null),
      ]) {
        await db
            .into(db.transactions)
            .insert(
              _transaction(category.id, date: date, recurringItemId: itemId),
            );
      }

      expect(await db.select(db.transactions).get(), hasLength(5));
    });

    test('a soft-deleted payment frees its month', () async {
      final first = await db
          .into(db.transactions)
          .insertReturning(
            _transaction(
              category.id,
              date: '2026-11-03',
              recurringItemId: item.id,
            ),
          );
      await softDelete(db, db.transactions, first.id);

      await db
          .into(db.transactions)
          .insert(
            _transaction(
              category.id,
              date: '2026-11-04',
              recurringItemId: item.id,
            ),
          );

      expect(await db.select(db.transactions).get(), hasLength(2));
    });
  });
}
