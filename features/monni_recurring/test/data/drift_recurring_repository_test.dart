import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);

final class _Harness {
  _Harness(this.db, this.categories, this.transactions, this.recurring);

  final MonniDatabase db;
  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  final DriftRecurringRepository recurring;
  late final Category home;
  late final Category health;
  late final Category salary;

  /// A valid input for «Arriendo», with the given fields changed.
  RecurringItemInput input({
    String name = 'Arriendo',
    int amount = 1250000,
    String? categoryId,
    int dayOfMonth = 5,
    YearMonth? start,
    YearMonth? end,
  }) => RecurringItemInput(
    name: name,
    amount: Money(amount),
    categoryId: categoryId ?? home.id,
    dayOfMonth: dayOfMonth,
    startMonth: start ?? _nov,
    endMonth: end,
  );

  Future<RecurringItemRow> row(String id) =>
      (db.select(db.recurringItems)..where((r) => r.id.equals(id))).getSingle();

  Future<int> rowCount() async =>
      (await db.select(db.recurringItems).get()).length;
}

Future<_Harness> _harness() async {
  final db = openTestDatabase();
  final clock = steppingClock();
  final categories = DriftCategoryRepository(db, now: clock);
  final harness = _Harness(
    db,
    categories,
    DriftTransactionRepository(db, categories: categories, now: clock),
    DriftRecurringRepository(db, categories: categories, now: clock),
  );
  harness
    ..home = await categories.create(
      name: 'Hogar',
      kind: EntryKind.expense,
      icon: CategoryIcon.house,
    )
    ..health = await categories.create(
      name: 'Salud',
      kind: EntryKind.expense,
      icon: CategoryIcon.heart,
    )
    ..salary = await categories.create(
      name: 'Salario',
      kind: EntryKind.income,
      icon: CategoryIcon.banknote,
    );
  return harness;
}

Matcher _invalid(Set<RecurringProblem> problems) =>
    isA<RecurringItemInvalid>().having((f) => f.problems, 'problems', problems);

void main() {
  group('create', () {
    test('saves an active expense item with a normalized name', () async {
      final h = await _harness();

      final item = await h.recurring.create(
        h.input(name: '  Arriendo   casa ', end: YearMonth(2027, 6)),
      );

      expect(item.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(item.name, 'Arriendo casa');
      expect(item.kind, EntryKind.expense);
      expect(item.amount, const Money(1250000));
      expect(item.categoryId, h.home.id);
      expect(item.dayOfMonth, 5);
      expect(item.startMonth, _nov);
      expect(item.endMonth, YearMonth(2027, 6));
      expect(item.isActive, isTrue);
      final row = await h.row(item.id);
      expect(row.createdAt, row.updatedAt);
      expect(row.deletedAt, isNull);
      expect(await h.recurring.findById(item.id), item);
    });

    test('amount 0 and -1: invalid, nothing written', () async {
      final h = await _harness();

      for (final amount in [0, -1]) {
        await expectLater(
          h.recurring.create(h.input(amount: amount)),
          throwsA(_invalid({RecurringProblem.amountNotPositive})),
        );
      }
      expect(await h.rowCount(), 0);
    });

    test('day 0 and 32: invalid', () async {
      final h = await _harness();

      for (final day in [0, 32]) {
        await expectLater(
          h.recurring.create(h.input(dayOfMonth: day)),
          throwsA(_invalid({RecurringProblem.dayOutOfRange})),
        );
      }
      expect(await h.rowCount(), 0);
    });

    test('end before start: invalid', () async {
      final h = await _harness();

      await expectLater(
        h.recurring.create(h.input(start: YearMonth(2026, 12), end: _nov)),
        throwsA(_invalid({RecurringProblem.endBeforeStart})),
      );
    });

    test('every problem comes back at once', () async {
      final h = await _harness();

      await expectLater(
        h.recurring.create(h.input(name: ' ', amount: 0, dayOfMonth: 32)),
        throwsA(
          _invalid({
            RecurringProblem.nameEmpty,
            RecurringProblem.amountNotPositive,
            RecurringProblem.dayOutOfRange,
          }),
        ),
      );
    });

    test('category missing, income or archived: its failure', () async {
      final h = await _harness();
      await h.categories.archive(h.health.id);

      await expectLater(
        h.recurring.create(h.input(categoryId: 'nope')),
        throwsA(isA<RecurringCategoryNotFound>()),
      );
      await expectLater(
        h.recurring.create(h.input(categoryId: h.salary.id)),
        throwsA(isA<RecurringCategoryNotExpense>()),
      );
      await expectLater(
        h.recurring.create(h.input(categoryId: h.health.id)),
        throwsA(isA<RecurringCategoryArchived>()),
      );
      expect(await h.rowCount(), 0);
    });
  });

  group('update', () {
    test('replaces every field, refreshes updatedAt, keeps isActive', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      await h.recurring.pause(item.id);
      final before = await h.row(item.id);

      final updated = await h.recurring.update(
        item.id,
        h.input(
          name: 'Arriendo apto',
          amount: 1300000,
          categoryId: h.health.id,
          dayOfMonth: 31,
          start: YearMonth(2026, 12),
          end: YearMonth(2027, 12),
        ),
      );

      expect(updated.name, 'Arriendo apto');
      expect(updated.amount, const Money(1300000));
      expect(updated.categoryId, h.health.id);
      expect(updated.dayOfMonth, 31);
      expect(updated.startMonth, YearMonth(2026, 12));
      expect(updated.endMonth, YearMonth(2027, 12));
      expect(updated.isActive, isFalse);
      final after = await h.row(item.id);
      expect(after.updatedAt.isAfter(before.updatedAt), isTrue);
      expect(after.createdAt, before.createdAt);
    });

    test('a payment already registered keeps its amount and date', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      final payment = await h.transactions.create(
        TransactionInput(
          kind: EntryKind.expense,
          amount: const Money(1250000),
          categoryId: h.home.id,
          date: LocalDate(2026, 11, 5),
          isFixed: true,
          recurringItemId: item.id,
        ),
      );

      final updated = await h.recurring.update(
        item.id,
        h.input(amount: 1300000, dayOfMonth: 10),
      );

      expect(updated.amount, const Money(1300000));
      expect(updated.dueDateIn(_nov), LocalDate(2026, 11, 10));
      final kept = await h.transactions.findById(payment.id);
      expect(kept!.amount, const Money(1250000));
      expect(kept.date, LocalDate(2026, 11, 5));
      expect(kept.recurringItemId, item.id);
    });

    test('keeps its archived category, but cannot switch to another', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      await h.categories.archive(h.home.id);

      final kept = await h.recurring.update(item.id, h.input(amount: 1));
      expect(kept.categoryId, h.home.id);

      await h.categories.archive(h.health.id);
      await expectLater(
        h.recurring.update(item.id, h.input(categoryId: h.health.id)),
        throwsA(isA<RecurringCategoryArchived>()),
      );
    });

    test('invalid input: nothing changes', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      final before = await h.row(item.id);

      await expectLater(
        h.recurring.update(item.id, h.input(amount: 0)),
        throwsA(_invalid({RecurringProblem.amountNotPositive})),
      );
      expect(await h.row(item.id), before);
    });

    test('missing or deleted id: RecurringItemNotFound', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      await h.recurring.delete(item.id);

      for (final id in ['nope', item.id]) {
        await expectLater(
          h.recurring.update(id, h.input()),
          throwsA(isA<RecurringItemNotFound>()),
        );
      }
    });
  });

  group('pause and resume', () {
    test(
      'pausing leaves the active lists and the month, not watchAll',
      () async {
        final h = await _harness();
        final item = await h.recurring.create(h.input());
        final before = await h.row(item.id);

        await h.recurring.pause(item.id);

        final row = await h.row(item.id);
        expect(row.isActive, isFalse);
        expect(row.updatedAt.isAfter(before.updatedAt), isTrue);
        expect(await h.recurring.watchActive().first, isEmpty);
        expect(await h.recurring.watchForMonth(_nov).first, isEmpty);
        expect((await h.recurring.watchAll().first).map((i) => i.id), [
          item.id,
        ]);

        await h.recurring.resume(item.id);

        expect((await h.recurring.watchActive().first).single.id, item.id);
        expect(
          (await h.recurring.watchForMonth(_nov).first).single.id,
          item.id,
        );
      },
    );

    test('pausing twice or resuming an active item changes nothing', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());

      await h.recurring.resume(item.id);
      final active = await h.row(item.id);
      expect(active.updatedAt, active.createdAt);

      await h.recurring.pause(item.id);
      final paused = await h.row(item.id);
      await h.recurring.pause(item.id);
      expect(await h.row(item.id), paused);
    });

    test('a deleted item: RecurringItemNotFound', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      await h.recurring.delete(item.id);

      await expectLater(
        h.recurring.pause(item.id),
        throwsA(isA<RecurringItemNotFound>()),
      );
      await expectLater(
        h.recurring.resume(item.id),
        throwsA(isA<RecurringItemNotFound>()),
      );
    });
  });

  group('delete', () {
    test('soft delete: the row stays, every query leaves it out', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());

      await h.recurring.delete(item.id);

      expect((await h.row(item.id)).deletedAt, isNotNull);
      expect(await h.recurring.findById(item.id), isNull);
      expect(await h.recurring.watchAll().first, isEmpty);
      expect(await h.recurring.watchActive().first, isEmpty);
      expect(await h.recurring.watchForMonth(_nov).first, isEmpty);
    });

    test('deleting again or a missing id: RecurringItemNotFound', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      await h.recurring.delete(item.id);

      for (final id in [item.id, 'nope']) {
        await expectLater(
          h.recurring.delete(id),
          throwsA(isA<RecurringItemNotFound>()),
        );
      }
    });

    test('its payments stay alive, with the same item id and amount', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());
      final payment = await h.transactions.create(
        TransactionInput(
          kind: EntryKind.expense,
          amount: const Money(1250000),
          categoryId: h.home.id,
          date: LocalDate(2026, 11, 5),
          isFixed: true,
          recurringItemId: item.id,
        ),
      );

      await h.recurring.delete(item.id);

      final kept = await h.transactions.findById(payment.id);
      expect(kept!.isDeleted, isFalse);
      expect(kept.recurringItemId, item.id);
      expect(kept.amount, const Money(1250000));
      expect((await h.transactions.watchMonth(_nov).first).map((t) => t.id), [
        payment.id,
      ]);
      // A new payment to the deleted item is refused (transactions rule).
      await expectLater(
        h.transactions.create(
          TransactionInput(
            kind: EntryKind.expense,
            amount: const Money(1),
            categoryId: h.home.id,
            date: LocalDate(2026, 12, 5),
            recurringItemId: item.id,
          ),
        ),
        throwsA(isA<TransactionRecurringItemNotFound>()),
      );
    });
  });

  group('watchForMonth', () {
    test('November 2026: which items apply', () async {
      final h = await _harness();
      Future<String> add(
        String name, {
        YearMonth? start,
        YearMonth? end,
      }) async => (await h.recurring.create(
        h.input(name: name, start: start ?? YearMonth(2026, 1), end: end),
      )).name;

      await add('Activa sin fin');
      final paused = await h.recurring.create(h.input(name: 'Pausada'));
      await h.recurring.pause(paused.id);
      await add('Empieza en diciembre', start: YearMonth(2026, 12));
      await add('Terminó en octubre', end: YearMonth(2026, 10));
      await add('Termina en noviembre', end: _nov);
      await add('Solo noviembre', start: _nov, end: _nov);
      final deleted = await h.recurring.create(h.input(name: 'Borrada'));
      await h.recurring.delete(deleted.id);

      expect((await h.recurring.watchForMonth(_nov).first).map((i) => i.name), [
        'Activa sin fin',
        'Solo noviembre',
        'Termina en noviembre',
      ]);
    });

    test('across the new year: 2026-12 to 2027-01', () async {
      final h = await _harness();
      await h.recurring.create(
        h.input(start: YearMonth(2026, 12), end: YearMonth(2027, 1)),
      );

      for (final (month, applies) in [
        (_nov, false),
        (YearMonth(2026, 12), true),
        (YearMonth(2027, 1), true),
        (YearMonth(2027, 2), false),
      ]) {
        expect(
          (await h.recurring.watchForMonth(month).first).length,
          applies ? 1 : 0,
          reason: '$month',
        );
      }
    });

    test('an archived category does not stop the item', () async {
      final h = await _harness();
      final item = await h.recurring.create(h.input());

      await h.categories.archive(h.home.id);

      expect((await h.recurring.watchForMonth(_nov).first).single.id, item.id);
    });
  });

  group('lists', () {
    test('by name without case or accents, then by id', () async {
      final h = await _harness();
      for (final name in ['Énfasis', 'arriendo', 'Banco', 'enfermería']) {
        await h.recurring.create(h.input(name: name));
      }

      expect((await h.recurring.watchAll().first).map((i) => i.name), [
        'arriendo',
        'Banco',
        'Énfasis',
        'enfermería',
      ]);
    });

    test('a stream sees every change without subscribing again', () async {
      final h = await _harness();
      final seen = <List<String>>[];
      final subscription = h.recurring
          .watchForMonth(_nov)
          .listen(
            (items) => seen.add([
              for (final i in items) '${i.name}:${i.amount.pesos}',
            ]),
          );
      addTearDown(subscription.cancel);
      Future<void> settle() => pumpEventQueue();

      await settle();
      final item = await h.recurring.create(h.input());
      await settle();
      await h.recurring.update(item.id, h.input(amount: 1300000));
      await settle();
      await h.recurring.pause(item.id);
      await settle();
      await h.recurring.resume(item.id);
      await settle();
      await h.recurring.delete(item.id);
      await settle();

      expect(seen, [
        <String>[],
        ['Arriendo:1250000'],
        ['Arriendo:1300000'],
        <String>[],
        ['Arriendo:1300000'],
        <String>[],
      ]);
    });
  });

  test('findById: live item, or null when missing or deleted', () async {
    final h = await _harness();
    final item = await h.recurring.create(h.input());

    expect(await h.recurring.findById(item.id), item);
    expect(await h.recurring.findById('nope'), isNull);
    await h.recurring.delete(item.id);
    expect(await h.recurring.findById(item.id), isNull);
  });
}
