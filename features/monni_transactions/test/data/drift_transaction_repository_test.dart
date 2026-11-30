import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

void main() {
  late MonniDatabase db;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository repository;
  late Category market;
  late Category food;
  late Category salary;

  setUp(() async {
    db = openTestDatabase();
    final clock = steppingClock();
    categories = DriftCategoryRepository(db, now: clock);
    repository = DriftTransactionRepository(
      db,
      categories: categories,
      now: clock,
    );
    market = await categories.create(
      name: 'Mercado',
      kind: EntryKind.expense,
      icon: CategoryIcon.cart,
    );
    food = await categories.create(
      name: 'Comida',
      kind: EntryKind.expense,
      icon: CategoryIcon.coffee,
    );
    salary = await categories.create(
      name: 'Salario',
      kind: EntryKind.income,
      icon: CategoryIcon.arrowDown,
    );
  });

  TransactionInput input({
    EntryKind kind = EntryKind.expense,
    int pesos = 45000,
    String? categoryId,
    String date = '2026-11-15',
    String? note,
    bool isFixed = false,
    String? recurringItemId,
  }) => TransactionInput(
    kind: kind,
    amount: Money(pesos),
    categoryId:
        categoryId ?? (kind == EntryKind.expense ? market.id : salary.id),
    date: LocalDate.parse(date),
    note: note,
    isFixed: isFixed,
    recurringItemId: recurringItemId,
  );

  Future<List<String>> monthDates(String month) async =>
      (await repository.watchMonth(YearMonth.parse(month)).first)
          .map((t) => t.date.toString())
          .toList();

  Future<String> insertRecurringItem() async {
    final row = await db
        .into(db.recurringItems)
        .insertReturning(
          RecurringItemsCompanion.insert(
            name: 'Arriendo',
            kind: EntryKind.expense,
            amount: 1200000,
            categoryId: market.id,
            dayOfMonth: 5,
            startMonth: '2026-01',
          ),
        );
    return row.id;
  }

  group('create', () {
    test('create stores every field and returns it', () async {
      final created = await repository.create(input(isFixed: true));

      expect(created.kind, EntryKind.expense);
      expect(created.amount, const Money(45000));
      expect(created.categoryId, market.id);
      expect(created.date, LocalDate(2026, 11, 15));
      expect(created.note, isNull);
      expect(created.isFixed, isTrue);
      expect(created.recurringItemId, isNull);
      expect(created.isDeleted, isFalse);
      expect(created.createdAt.isUtc, isTrue);
      expect(created.updatedAt, created.createdAt);
      expect(await repository.findById(created.id), created);
    });

    test('create trims the note', () async {
      final created = await repository.create(input(note: '  Almuerzo  '));
      final blank = await repository.create(input(note: '   '));

      expect(created.note, 'Almuerzo');
      expect(blank.note, isNull);
    });

    test('create rejects zero and negative amounts', () async {
      for (final pesos in [0, -1, Money.maxPesos + 1]) {
        await expectLater(
          repository.create(input(pesos: pesos)),
          throwsA(isA<TransactionAmountInvalid>()),
          reason: '$pesos',
        );
      }
      expect(await monthDates('2026-11'), isEmpty);
    });

    test('create rejects an unknown category', () async {
      await expectLater(
        repository.create(input(categoryId: 'missing')),
        throwsA(isA<TransactionCategoryNotFound>()),
      );
    });

    test('create rejects a deleted category', () async {
      await categories.delete(food.id);

      await expectLater(
        repository.create(input(categoryId: food.id)),
        throwsA(isA<TransactionCategoryNotFound>()),
      );
    });

    test('create rejects a category of the other kind', () async {
      await expectLater(
        repository.create(input(categoryId: salary.id)),
        throwsA(isA<TransactionCategoryKindMismatch>()),
      );
      await expectLater(
        repository.create(input(kind: EntryKind.income, categoryId: market.id)),
        throwsA(isA<TransactionCategoryKindMismatch>()),
      );
    });

    test('create rejects an archived category', () async {
      await categories.archive(food.id);

      await expectLater(
        repository.create(input(categoryId: food.id)),
        throwsA(isA<TransactionCategoryArchived>()),
      );
    });

    test('create rejects an unknown recurring item', () async {
      await expectLater(
        repository.create(input(recurringItemId: 'missing')),
        throwsA(isA<TransactionRecurringItemNotFound>()),
      );
    });

    test('recurringItemId round trips', () async {
      final itemId = await insertRecurringItem();

      final created = await repository.create(
        input(recurringItemId: itemId, isFixed: true),
      );

      expect(created.recurringItemId, itemId);
      expect((await repository.findById(created.id))!.recurringItemId, itemId);
    });
  });

  group('update', () {
    test('update changes the fields and bumps updatedAt', () async {
      final created = await repository.create(input());

      final updated = await repository.update(
        created.id,
        input(
          pesos: 52000,
          categoryId: food.id,
          date: '2026-11-28',
          note: 'Cena',
        ),
      );

      expect(updated.id, created.id);
      expect(updated.amount, const Money(52000));
      expect(updated.categoryId, food.id);
      expect(updated.date, LocalDate(2026, 11, 28));
      expect(updated.note, 'Cena');
      expect(updated.createdAt, created.createdAt);
      expect(updated.updatedAt.isAfter(created.updatedAt), isTrue);
    });

    test('update keeps an archived category that did not change', () async {
      final created = await repository.create(input(categoryId: food.id));
      await categories.archive(food.id);

      final updated = await repository.update(
        created.id,
        input(categoryId: food.id, pesos: 60000),
      );

      expect(updated.categoryId, food.id);
      expect(updated.amount, const Money(60000));
    });

    test('update rejects switching to an archived category', () async {
      final created = await repository.create(input());
      await categories.archive(food.id);

      await expectLater(
        repository.update(created.id, input(categoryId: food.id)),
        throwsA(isA<TransactionCategoryArchived>()),
      );
    });

    test('update rejects a kind that does not match the category', () async {
      final created = await repository.create(input());

      await expectLater(
        repository.update(
          created.id,
          input(kind: EntryKind.income, categoryId: market.id),
        ),
        throwsA(isA<TransactionCategoryKindMismatch>()),
      );
    });

    test('update of an unknown or deleted id is not found', () async {
      await expectLater(
        repository.update('missing', input()),
        throwsA(isA<TransactionNotFound>()),
      );
      final created = await repository.create(input());
      await repository.delete(created.id);
      await expectLater(
        repository.update(created.id, input()),
        throwsA(isA<TransactionNotFound>()),
      );
    });
  });

  group('delete and restore', () {
    test(
      'delete soft deletes: gone from the month, findById still returns it',
      () async {
        final created = await repository.create(input());

        await repository.delete(created.id);

        expect(await monthDates('2026-11'), isEmpty);
        final found = await repository.findById(created.id);
        expect(found!.isDeleted, isTrue);
        expect(found.deletedAt!.isUtc, isTrue);
      },
    );

    test('restore brings it back and bumps updatedAt', () async {
      final created = await repository.create(input());
      await repository.delete(created.id);
      final deleted = (await repository.findById(created.id))!;

      await repository.restore(created.id);

      final restored = (await repository.findById(created.id))!;
      expect(restored.isDeleted, isFalse);
      expect(restored.updatedAt.isAfter(deleted.updatedAt), isTrue);
      expect(await monthDates('2026-11'), ['2026-11-15']);
    });

    test(
      'restore is rejected when the category was deleted meanwhile',
      () async {
        final created = await repository.create(input(categoryId: food.id));
        await repository.delete(created.id);
        // With no live transaction left, the category can be deleted.
        expect(await categories.delete(food.id), CategoryDeletion.deleted);

        await expectLater(
          repository.restore(created.id),
          throwsA(isA<TransactionCategoryNotFound>()),
        );
        expect((await repository.findById(created.id))!.isDeleted, isTrue);
      },
    );

    test('delete of an unknown id is not found', () async {
      await expectLater(
        repository.delete('missing'),
        throwsA(isA<TransactionNotFound>()),
      );
      await expectLater(
        repository.restore('missing'),
        throwsA(isA<TransactionNotFound>()),
      );
    });
  });

  group('watchMonth', () {
    test(
      'watchMonth includes the first and the last day of the month',
      () async {
        await repository.create(input(date: '2026-11-01'));
        await repository.create(input(date: '2026-11-30'));

        expect(await monthDates('2026-11'), ['2026-11-30', '2026-11-01']);
      },
    );

    test('watchMonth excludes the last day of the previous month '
        'and the first of the next', () async {
      await repository.create(input(date: '2026-10-31'));
      await repository.create(input(date: '2026-11-16'));
      await repository.create(input(date: '2026-12-01'));

      expect(await monthDates('2026-11'), ['2026-11-16']);
      expect(await monthDates('2026-10'), ['2026-10-31']);
      expect(await monthDates('2026-12'), ['2026-12-01']);
    });

    test('watchMonth handles February in a leap year (2028-02-29)', () async {
      await repository.create(input(date: '2028-02-28'));
      await repository.create(input(date: '2028-02-29'));
      await repository.create(input(date: '2028-03-01'));

      expect(await monthDates('2028-02'), ['2028-02-29', '2028-02-28']);
      expect(await monthDates('2028-03'), ['2028-03-01']);
    });

    test('watchMonth crosses December to January correctly', () async {
      await repository.create(input(date: '2026-12-31'));
      await repository.create(input(date: '2027-01-01'));

      expect(await monthDates('2026-12'), ['2026-12-31']);
      expect(await monthDates('2027-01'), ['2027-01-01']);
    });

    test(
      'watchMonth orders by date desc, then newest first within a day',
      () async {
        final older = await repository.create(input(date: '2026-11-30'));
        final earlierDay = await repository.create(input(date: '2026-11-02'));
        final newer = await repository.create(input(date: '2026-11-30'));

        final ids = (await repository.watchMonth(YearMonth(2026, 11)).first)
            .map((t) => t.id);

        expect(ids, [newer.id, older.id, earlierDay.id]);
      },
    );

    test('watchMonth emits again after create, update and delete', () async {
      final emissions = repository
          .watchMonth(YearMonth(2026, 11))
          .map((list) => list.map((t) => t.amount.pesos).toList());
      final expectation = expectLater(
        emissions,
        emitsInOrder([
          <int>[],
          [45000],
          [50000],
          <int>[],
        ]),
      );

      await pumpEventQueue();
      final created = await repository.create(input());
      await pumpEventQueue();
      await repository.update(created.id, input(pesos: 50000));
      await pumpEventQueue();
      await repository.delete(created.id);

      await expectation;
    });
  });

  group('watchMonthSummary', () {
    test(
      'watchMonthSummary sums the month and excludes soft-deleted ones',
      () async {
        await repository.create(input(kind: EntryKind.income, pesos: 3800000));
        await repository.create(input(pesos: 185400));
        final deleted = await repository.create(input(pesos: 999999));
        await repository.delete(deleted.id);
        // Other months do not count.
        await repository.create(input(pesos: 70000, date: '2026-12-01'));

        final summary = await repository
            .watchMonthSummary(YearMonth(2026, 11))
            .first;

        expect(summary.income, const Money(3800000));
        expect(summary.expenses, const Money(185400));
        expect(summary.available, const Money(3614600));
      },
    );

    test('watchMonthSummary of an empty month is zero', () async {
      final summary = await repository
          .watchMonthSummary(YearMonth(2026, 11))
          .first;

      expect(summary, MonthSummary.empty);
    });
  });
}
