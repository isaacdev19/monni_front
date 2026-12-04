import 'package:core/core.dart';
import 'package:drift/drift.dart' show Value;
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

    test('update rejects a category of the other kind', () async {
      final created = await repository.create(input());

      await expectLater(
        repository.update(created.id, input(categoryId: salary.id)),
        throwsA(isA<TransactionCategoryKindMismatch>()),
      );
    });

    test('update never changes the kind, and writes nothing', () async {
      final expense = await repository.create(input());
      final income = await repository.create(input(kind: EntryKind.income));

      await expectLater(
        repository.update(
          expense.id,
          input(kind: EntryKind.income, pesos: 9000),
        ),
        throwsA(
          isA<TransactionKindChanged>().having((f) => f.id, 'id', expense.id),
        ),
      );
      await expectLater(
        repository.update(income.id, input()),
        throwsA(isA<TransactionKindChanged>()),
      );
      expect(await repository.findById(expense.id), expense);
      expect(await repository.findById(income.id), income);
    });

    test('a plain transaction can move to another month', () async {
      final created = await repository.create(input());

      final moved = await repository.update(
        created.id,
        input(date: '2026-10-31'),
      );

      expect(moved.date, LocalDate(2026, 10, 31));
      expect(await monthDates('2026-11'), isEmpty);
      expect(await monthDates('2026-10'), ['2026-10-31']);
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

  group('month by day and kind', () {
    Future<List<DayGroup>> byDay(
      String month, {
      TransactionFilter filter = TransactionFilter.all,
    }) => repository
        .watchMonthByDay(YearMonth.parse(month), filter: filter)
        .first;

    List<(String, int)> datesAndNets(List<DayGroup> groups) => [
      for (final g in groups) (g.date.toString(), g.net.pesos),
    ];

    Future<void> seedNovember() async {
      // Nov 30: income 3.800.000, expenses 185.400 and 52.700.
      await repository.create(
        input(kind: EntryKind.income, pesos: 3800000, date: '2026-11-30'),
      );
      await repository.create(input(pesos: 185400, date: '2026-11-30'));
      await repository.create(input(pesos: 52700, date: '2026-11-30'));
      // Nov 29: expenses 68.200 and 38.600.
      await repository.create(input(pesos: 68200, date: '2026-11-29'));
      await repository.create(input(pesos: 38600, date: '2026-11-29'));
      // Nov 2: an income only.
      await repository.create(
        input(kind: EntryKind.income, pesos: 200000, date: '2026-11-02'),
      );
    }

    test('watchMonth filters by kind: all, expenses, incomes', () async {
      await seedNovember();
      final month = YearMonth(2026, 11);

      Future<List<EntryKind>> kinds(TransactionFilter filter) async =>
          (await repository.watchMonth(month, filter: filter).first)
              .map((t) => t.kind)
              .toList();

      expect(await kinds(TransactionFilter.all), hasLength(6));
      expect(
        await kinds(TransactionFilter.expenses),
        everyElement(EntryKind.expense),
      );
      expect(await kinds(TransactionFilter.expenses), hasLength(4));
      expect(
        await kinds(TransactionFilter.incomes),
        everyElement(EntryKind.income),
      );
      expect(await kinds(TransactionFilter.incomes), hasLength(2));
    });

    test('watchMonthByDay groups the month and nets each day', () async {
      await seedNovember();

      final groups = await byDay('2026-11');

      expect(datesAndNets(groups), [
        ('2026-11-30', 3561900),
        ('2026-11-29', -106800),
        ('2026-11-02', 200000),
      ]);
      // Within a day, the most recently created first.
      expect(groups.first.transactions.map((t) => t.amount.pesos), [
        52700,
        185400,
        3800000,
      ]);
    });

    test(
      'watchMonthByDay with the expenses filter nets only expenses',
      () async {
        await seedNovember();

        expect(
          datesAndNets(
            await byDay('2026-11', filter: TransactionFilter.expenses),
          ),
          [('2026-11-30', -238100), ('2026-11-29', -106800)],
        );
      },
    );

    test('watchMonthByDay with the incomes filter nets only incomes', () async {
      await seedNovember();

      expect(
        datesAndNets(await byDay('2026-11', filter: TransactionFilter.incomes)),
        [('2026-11-30', 3800000), ('2026-11-02', 200000)],
      );
    });

    test('December 2026 includes the 31st and not January 1; January 2027 '
        'the other way round', () async {
      await repository.create(input(pesos: 1000, date: '2026-12-31'));
      await repository.create(input(pesos: 2000, date: '2027-01-01'));

      expect(datesAndNets(await byDay('2026-12')), [('2026-12-31', -1000)]);
      expect(datesAndNets(await byDay('2027-01')), [('2027-01-01', -2000)]);
    });

    test('February 2028 (leap) includes the 29th; February 2026 ends on the '
        '28th and leaves out March 1', () async {
      await repository.create(input(pesos: 1000, date: '2028-02-29'));
      await repository.create(input(pesos: 2000, date: '2028-03-01'));
      await repository.create(input(pesos: 3000, date: '2026-02-28'));
      await repository.create(input(pesos: 4000, date: '2026-03-01'));

      expect(datesAndNets(await byDay('2028-02')), [('2028-02-29', -1000)]);
      expect(datesAndNets(await byDay('2026-02')), [('2026-02-28', -3000)]);
    });

    test(
      'soft-deleted transactions are excluded from groups and day totals',
      () async {
        await repository.create(input(pesos: 10000, date: '2026-11-30'));
        final gone = await repository.create(
          input(pesos: 999999, date: '2026-11-30'),
        );
        final onlyOne = await repository.create(
          input(pesos: 5000, date: '2026-11-29'),
        );
        await repository.delete(gone.id);
        await repository.delete(onlyOne.id);

        final groups = await byDay('2026-11');

        expect(datesAndNets(groups), [('2026-11-30', -10000)]);
        expect(groups.single.transactions, hasLength(1));
      },
    );

    test('a day without transactions does not appear', () async {
      await repository.create(input(date: '2026-11-30'));
      await repository.create(input(date: '2026-11-28'));

      expect((await byDay('2026-11')).map((g) => g.date.toString()), [
        '2026-11-30',
        '2026-11-28',
      ]);
    });

    test('watchMonthByDay emits again after create and delete', () async {
      final emissions = repository
          .watchMonthByDay(YearMonth(2026, 11))
          .map(datesAndNets);
      final expectation = expectLater(
        emissions,
        emitsInOrder([
          <(String, int)>[],
          [('2026-11-30', -45000)],
          <(String, int)>[],
        ]),
      );

      await pumpEventQueue();
      final created = await repository.create(input(date: '2026-11-30'));
      await pumpEventQueue();
      await repository.delete(created.id);

      await expectation;
    });

    test('a day whose incomes and expenses cancel out keeps its group with '
        'net zero', () async {
      await repository.create(input(pesos: 89900, date: '2026-11-03'));
      await repository.create(
        input(kind: EntryKind.income, pesos: 89900, date: '2026-11-03'),
      );

      final groups = await byDay('2026-11');

      expect(groups.single.net, Money.zero);
      expect(groups.single.transactions, hasLength(2));
    });

    test('a filter that empties the month gives no groups while the month '
        'itself still has transactions', () async {
      await repository.create(input(pesos: 52700, date: '2026-11-30'));
      final month = YearMonth(2026, 11);

      expect(
        await byDay('2026-11', filter: TransactionFilter.incomes),
        isEmpty,
      );
      // The screen tells "filter empty" from "month empty" with these.
      expect(await byDay('2026-11'), hasLength(1));
      expect(
        await repository.watchMonthSummary(month).first,
        isNot(MonthSummary.empty),
      );
    });

    test('watchMonthSummary ignores the filter', () async {
      await seedNovember();

      final summary = await repository
          .watchMonthSummary(YearMonth(2026, 11))
          .first;

      expect(summary.income, const Money(4000000));
      expect(summary.expenses, const Money(344900));
    });
  });

  group('latest', () {
    Future<List<String>> latestDates(int limit) async =>
        (await repository.watchLatest(limit: limit).first)
            .map((t) => t.date.toString())
            .toList();

    test('takes the newest across months and years, up to the limit', () async {
      await repository.create(input(date: '2026-11-02'));
      await repository.create(input(date: '2027-01-01'));
      await repository.create(input(date: '2026-12-31'));
      await repository.create(input(date: '2026-10-15'));
      await repository.create(input(date: '2026-12-01'));

      expect(await latestDates(4), [
        '2027-01-01',
        '2026-12-31',
        '2026-12-01',
        '2026-11-02',
      ]);
      expect(await latestDates(10), hasLength(5));
    });

    test('within a day, the most recently created first', () async {
      final first = await repository.create(input(pesos: 1000));
      final second = await repository.create(input(pesos: 2000));

      final latest = await repository.watchLatest(limit: 4).first;

      expect(latest.map((t) => t.id), [second.id, first.id]);
    });

    test('leaves deleted transactions out and fills with older ones', () async {
      await repository.create(input(date: '2026-11-01'));
      await repository.create(input(date: '2026-11-02'));
      final gone = await repository.create(input(date: '2026-11-03'));
      await repository.delete(gone.id);

      expect(await latestDates(2), ['2026-11-02', '2026-11-01']);
    });

    test('nothing gives an empty list', () async {
      expect(await repository.watchLatest(limit: 4).first, isEmpty);
    });

    test('the limit is greater than 0', () {
      expect(() => repository.watchLatest(limit: 0), throwsArgumentError);
    });

    test('emits again after create and delete', () async {
      final emissions = repository
          .watchLatest(limit: 4)
          .map((list) => list.length);
      final expectation = expectLater(emissions, emitsInOrder([0, 1, 0]));

      await pumpEventQueue();
      final created = await repository.create(input());
      await pumpEventQueue();
      await repository.delete(created.id);

      await expectation;
    });
  });

  group('recurring payments', () {
    final nov = YearMonth(2026, 11);
    late String rent;

    setUp(() async {
      rent = await insertRecurringItem();
    });

    TransactionInput payment({
      String date = '2026-11-03',
      int pesos = 1200000,
      String? categoryId,
      String? itemId,
    }) => input(
      pesos: pesos,
      date: date,
      categoryId: categoryId,
      note: 'Arriendo',
      isFixed: true,
      recurringItemId: itemId ?? rent,
    );

    Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

    test(
      'payRecurring creates the payment once; paying again returns it',
      () async {
        final first = await repository.payRecurring(payment());
        final again = await repository.payRecurring(
          payment(date: '2026-11-20', pesos: 1),
        );

        expect(again.id, first.id);
        expect(again.amount, const Money(1200000));
        expect(first.isFixed, isTrue);
        expect(first.recurringItemId, rent);
        expect(first.note, 'Arriendo');
        expect(await rows(), hasLength(1));
      },
    );

    test('two payments at once still make one', () async {
      final both = await Future.wait([
        repository.payRecurring(payment()),
        repository.payRecurring(payment(date: '2026-11-04')),
      ]);

      expect(both[0].id, both[1].id);
      expect(await rows(), hasLength(1));
    });

    test('another month is another payment', () async {
      await repository.payRecurring(payment());
      await repository.payRecurring(payment(date: '2026-12-03'));

      expect(await rows(), hasLength(2));
    });

    test('accepts an archived category, unlike create', () async {
      await categories.archive(market.id);

      final paid = await repository.payRecurring(payment());

      expect(paid.categoryId, market.id);
      await expectLater(
        repository.create(input(date: '2026-11-04')),
        throwsA(isA<TransactionCategoryArchived>()),
      );
    });

    test('rejects what is not a fixed expense of an item', () async {
      expect(
        () => repository.payRecurring(input(isFixed: true)),
        throwsArgumentError,
      );
      expect(
        () => repository.payRecurring(input(recurringItemId: rent)),
        throwsArgumentError,
      );
      expect(
        () => repository.payRecurring(
          input(kind: EntryKind.income, isFixed: true, recurringItemId: rent),
        ),
        throwsArgumentError,
      );
    });

    test('amount and item are checked', () async {
      await expectLater(
        repository.payRecurring(payment(pesos: 0)),
        throwsA(isA<TransactionAmountInvalid>()),
      );
      await expectLater(
        repository.payRecurring(payment(itemId: 'missing')),
        throwsA(isA<TransactionRecurringItemNotFound>()),
      );
      expect(await rows(), isEmpty);
    });

    test('create and update clash with a live payment of that month', () async {
      await repository.payRecurring(payment());

      await expectLater(
        repository.create(payment(date: '2026-11-20')),
        throwsA(
          isA<TransactionRecurringAlreadyPaid>()
              .having((f) => f.recurringItemId, 'item', rent)
              .having((f) => f.month, 'month', nov),
        ),
      );
      // A plain November expense that becomes the item's payment.
      final plain = await repository.create(input(date: '2026-11-25'));
      await expectLater(
        repository.update(plain.id, payment(date: '2026-11-25')),
        throwsA(isA<TransactionRecurringAlreadyPaid>()),
      );
    });

    test(
      'a payment changes its day, amount and note within its month',
      () async {
        final paid = await repository.payRecurring(payment());

        final edited = await repository.update(
          paid.id,
          payment(date: '2026-11-30', pesos: 1300000),
        );

        expect(edited.date, LocalDate(2026, 11, 30));
        expect(edited.amount, const Money(1300000));
        expect(edited.recurringItemId, rent);
        expect(edited.isFixed, isTrue);
        expect(edited.updatedAt.isAfter(paid.updatedAt), isTrue);
        expect((await repository.findRecurringPayment(rent, nov))!.id, paid.id);
      },
    );

    test(
      'a payment never moves to another month, and writes nothing',
      () async {
        final paid = await repository.payRecurring(payment());

        for (final date in ['2026-12-01', '2026-10-31', '2027-11-03']) {
          await expectLater(
            repository.update(paid.id, payment(date: date)),
            throwsA(
              isA<TransactionPaymentMonthChanged>()
                  .having((f) => f.id, 'id', paid.id)
                  .having((f) => f.month, 'month', nov),
            ),
          );
        }
        expect(await repository.findById(paid.id), paid);
      },
    );

    test('the payment of a deleted item can still be edited', () async {
      final paid = await repository.payRecurring(payment());
      await (db.update(db.recurringItems)..where((r) => r.id.equals(rent)))
          .write(RecurringItemsCompanion(deletedAt: Value(DateTime.utc(2026))));

      final edited = await repository.update(paid.id, payment(pesos: 1250000));

      expect(edited.amount, const Money(1250000));
      expect(edited.recurringItemId, rent);
      // Linking another transaction to the deleted item is still refused.
      final plain = await repository.create(input(date: '2026-12-02'));
      await expectLater(
        repository.update(plain.id, payment(date: '2026-12-02')),
        throwsA(isA<TransactionRecurringItemNotFound>()),
      );
    });

    test('restore brings an undone payment back', () async {
      final paid = await repository.payRecurring(payment());
      await repository.undoRecurringPayment(rent, nov);

      await repository.restore(paid.id);

      expect((await repository.findRecurringPayment(rent, nov))!.id, paid.id);
    });

    test('restore of a payment whose month was paid again clashes', () async {
      final first = await repository.payRecurring(payment());
      await repository.undoRecurringPayment(rent, nov);
      final second = await repository.payRecurring(payment(date: '2026-11-04'));

      await expectLater(
        repository.restore(first.id),
        throwsA(
          isA<TransactionRecurringAlreadyPaid>()
              .having((f) => f.recurringItemId, 'item', rent)
              .having((f) => f.month, 'month', nov),
        ),
      );
      expect((await repository.findById(first.id))!.isDeleted, isTrue);
      expect((await repository.findRecurringPayment(rent, nov))!.id, second.id);
    });

    test('findRecurringPayment: the live one of that month only', () async {
      expect(await repository.findRecurringPayment(rent, nov), isNull);
      final paid = await repository.payRecurring(payment(date: '2026-11-30'));
      await repository.payRecurring(payment(date: '2026-12-01'));

      expect((await repository.findRecurringPayment(rent, nov))!.id, paid.id);
      expect(
        await repository.findRecurringPayment(rent, YearMonth(2026, 10)),
        isNull,
      );
    });

    test('undo soft deletes the payment; undoing again does nothing', () async {
      final paid = await repository.payRecurring(payment());

      await repository.undoRecurringPayment(rent, nov);
      await repository.undoRecurringPayment(rent, nov);

      final row = (await rows()).single;
      expect(row.id, paid.id);
      expect(row.deletedAt, isNotNull);
      expect(await repository.findRecurringPayment(rent, nov), isNull);
      expect(await monthDates('2026-11'), isEmpty);
    });

    test('undo without a payment does nothing and does not fail', () async {
      await repository.undoRecurringPayment(rent, nov);

      expect(await rows(), isEmpty);
    });

    test('undo touches only that item and that month', () async {
      final other = await insertRecurringItem();
      await repository.payRecurring(payment());
      await repository.payRecurring(payment(date: '2026-12-03'));
      await repository.payRecurring(payment(itemId: other));
      await repository.create(input(date: '2026-11-03'));

      await repository.undoRecurringPayment(rent, nov);

      final live = (await rows()).where((r) => r.deletedAt == null);
      expect(live, hasLength(3));
    });

    test('pay, undo and pay again: a new transaction', () async {
      final first = await repository.payRecurring(payment());
      await repository.undoRecurringPayment(rent, nov);

      final second = await repository.payRecurring(payment(date: '2026-11-04'));

      expect(second.id, isNot(first.id));
      expect((await repository.findRecurringPayment(rent, nov))!.id, second.id);
    });

    test(
      'two live payments of an item in a month: the most recent shows',
      () async {
        // Only possible without the unique index (data from before v2).
        await db.customStatement('DROP INDEX transactions_recurring_month');
        await repository.create(payment());
        final latest = await repository.create(payment(date: '2026-11-20'));
        final sameDay = await repository.create(payment(date: '2026-11-20'));

        final payments = await repository.watchRecurringPayments(nov).first;

        expect(payments[rent]!.id, sameDay.id);
        expect(latest.id, isNot(sameDay.id));
        await repository.delete(sameDay.id);
        expect(
          (await repository.watchRecurringPayments(nov).first)[rent]!.id,
          latest.id,
        );
      },
    );

    test('watchRecurringPayments follows pay and undo, by item', () async {
      final seen = <Map<String, String>>[];
      final subscription = repository
          .watchRecurringPayments(nov)
          .listen(
            (payments) => seen.add({
              for (final MapEntry(:key, :value) in payments.entries)
                key: value.date.toString(),
            }),
          );
      addTearDown(subscription.cancel);
      Future<void> settle() => pumpEventQueue();

      await settle();
      await repository.create(input(date: '2026-11-02'));
      await settle();
      await repository.payRecurring(payment());
      await settle();
      await repository.payRecurring(payment(date: '2026-12-03'));
      await settle();
      await repository.undoRecurringPayment(rent, nov);
      await settle();

      // Every write emits again; a December payment changes nothing here.
      expect(seen, [
        <String, String>{},
        <String, String>{},
        {rent: '2026-11-03'},
        {rent: '2026-11-03'},
        <String, String>{},
      ]);
    });
  });
}
