import 'package:core/core.dart';
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);
final _oct = YearMonth(2026, 10);

void main() {
  late MonniDatabase db;
  late DriftCategoryRepository categories;
  late DriftBudgetRepository budgets;
  late Category food;
  late Category transport;
  late Category home;
  late Category salary;

  setUp(() async {
    db = openTestDatabase();
    final clock = steppingClock();
    categories = DriftCategoryRepository(db, now: clock);
    budgets = DriftBudgetRepository(db, categories: categories, now: clock);
    Future<Category> expense(String name, CategoryIcon icon) =>
        categories.create(name: name, kind: EntryKind.expense, icon: icon);
    food = await expense('Alimentación', CategoryIcon.cart);
    transport = await expense('Transporte', CategoryIcon.car);
    home = await expense('Hogar', CategoryIcon.house);
    salary = await categories.create(
      name: 'Salario',
      kind: EntryKind.income,
      icon: CategoryIcon.banknote,
    );
  });

  Future<List<BudgetLimit>> month(YearMonth month) =>
      budgets.watchMonth(month).first;

  Future<List<(String, int)>> limitsOf(YearMonth month) async => [
    for (final limit in await budgets.watchMonth(month).first)
      (limit.categoryId, limit.limit.pesos),
  ];

  /// Every row of [month], deleted ones included.
  Future<List<BudgetRow>> rowsOf(YearMonth month) => (db.select(
    db.budgets,
  )..where((b) => b.month.equals(month.toString()))).get();

  group('set and read', () {
    test('creates a limit with a UUID and timestamps', () async {
      final created = await budgets.setLimit(
        _nov,
        food.id,
        const Money(650000),
      );

      expect(created.month, _nov);
      expect(created.categoryId, food.id);
      expect(created.limit, const Money(650000));
      expect(created.id, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(created.createdAt.isUtc, isTrue);
      expect(await month(_nov), [created]);
    });

    test('a second set of the same month and category updates it', () async {
      final first = await budgets.setLimit(_nov, food.id, const Money(650000));

      final second = await budgets.setLimit(_nov, food.id, const Money(700000));

      expect(second.id, first.id);
      expect(second.limit, const Money(700000));
      expect(second.updatedAt.isAfter(first.updatedAt), isTrue);
      expect(second.createdAt, first.createdAt);
      expect(await rowsOf(_nov), hasLength(1));
    });

    test('other categories and months are separate limits', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));
      await budgets.setLimit(_nov, transport.id, const Money(300000));
      await budgets.setLimit(_oct, food.id, const Money(600000));

      expect(await limitsOf(_nov), [(food.id, 650000), (transport.id, 300000)]);
      expect(await limitsOf(_oct), [(food.id, 600000)]);
    });

    test('the index allows one live row per month and category', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));

      await expectLater(
        db
            .into(db.budgets)
            .insert(
              BudgetsCompanion.insert(
                month: '2026-11',
                categoryId: food.id,
                limitAmount: 1000,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('watchMonth emits again on set, update and remove', () async {
      final emissions = budgets
          .watchMonth(_nov)
          .map((limits) => [for (final l in limits) l.limit.pesos]);
      final expectation = expectLater(
        emissions,
        emitsInOrder([
          <int>[],
          [1000],
          [2000],
          <int>[],
        ]),
      );

      await pumpEventQueue();
      await budgets.setLimit(_nov, food.id, const Money(1000));
      await pumpEventQueue();
      await budgets.setLimit(_nov, food.id, const Money(2000));
      await pumpEventQueue();
      await budgets.removeLimit(_nov, food.id);

      await expectation;
    });
  });

  group('remove (soft delete)', () {
    test('drops the limit from the month but keeps the row', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));

      await budgets.removeLimit(_nov, food.id);

      expect(await month(_nov), isEmpty);
      final rows = await rowsOf(_nov);
      expect(rows.single.deletedAt, isNotNull);
    });

    test('removing twice, or what was never set, does nothing', () async {
      await budgets.removeLimit(_nov, food.id);
      await budgets.setLimit(_nov, food.id, const Money(1000));
      await budgets.removeLimit(_nov, food.id);
      await budgets.removeLimit(_nov, food.id);

      expect(await month(_nov), isEmpty);
    });

    test('a removed limit can be set again, as a new row', () async {
      final first = await budgets.setLimit(_nov, food.id, const Money(1000));
      await budgets.removeLimit(_nov, food.id);

      final again = await budgets.setLimit(_nov, food.id, const Money(2000));

      expect(again.id, isNot(first.id));
      expect(await rowsOf(_nov), hasLength(2));
    });
  });

  group('invalid limits are rejected before writing', () {
    for (final pesos in [0, -1, Money.maxPesos + 1]) {
      test('$pesos', () async {
        await expectLater(
          budgets.setLimit(_nov, food.id, Money(pesos)),
          throwsA(isA<BudgetLimitInvalid>()),
        );
        expect(await rowsOf(_nov), isEmpty);
      });
    }

    test('the largest limit is fine', () async {
      final limit = await budgets.setLimit(
        _nov,
        food.id,
        const Money(Money.maxPesos),
      );
      expect(limit.limit, const Money(Money.maxPesos));
    });
  });

  group('category checks', () {
    test('a category that does not exist', () async {
      await expectLater(
        budgets.setLimit(_nov, 'missing', const Money(1000)),
        throwsA(isA<BudgetCategoryNotFound>()),
      );
    });

    test('a deleted category', () async {
      await categories.delete(home.id);

      await expectLater(
        budgets.setLimit(_nov, home.id, const Money(1000)),
        throwsA(isA<BudgetCategoryNotFound>()),
      );
    });

    test('an income category has no limit', () async {
      await expectLater(
        budgets.setLimit(_nov, salary.id, const Money(1000)),
        throwsA(isA<BudgetCategoryNotExpense>()),
      );
    });

    test('an archived category cannot get or change a limit, but keeps the '
        'one it had', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));
      await categories.archive(food.id);

      await expectLater(
        budgets.setLimit(_nov, food.id, const Money(1000)),
        throwsA(isA<BudgetCategoryArchived>()),
      );
      expect(await limitsOf(_nov), [(food.id, 650000)]);
      // Removing it is still allowed.
      await budgets.removeLimit(_nov, food.id);
      expect(await month(_nov), isEmpty);
    });
  });

  group('saveLimits (all or nothing)', () {
    test('creates, updates and removes at once', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));
      await budgets.setLimit(_nov, home.id, const Money(800000));

      await budgets.saveLimits(_nov, {
        food.id: const Money(700000),
        transport.id: const Money(300000),
        home.id: null,
      });

      expect(await limitsOf(_nov), [(food.id, 700000), (transport.id, 300000)]);
    });

    test('an invalid amount in the middle changes nothing', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));

      await expectLater(
        budgets.saveLimits(_nov, {
          food.id: const Money(1),
          transport.id: Money.zero,
          home.id: null,
        }),
        throwsA(isA<BudgetLimitInvalid>()),
      );

      expect(await limitsOf(_nov), [(food.id, 650000)]);
    });

    test('an archived or income category rolls everything back', () async {
      await budgets.setLimit(_nov, food.id, const Money(650000));
      await categories.archive(home.id);

      await expectLater(
        budgets.saveLimits(_nov, {
          food.id: null,
          transport.id: const Money(300000),
          home.id: const Money(800000),
        }),
        throwsA(isA<BudgetCategoryArchived>()),
      );
      await expectLater(
        budgets.saveLimits(_nov, {
          transport.id: const Money(300000),
          salary.id: const Money(1000),
        }),
        throwsA(isA<BudgetCategoryNotExpense>()),
      );

      expect(await limitsOf(_nov), [(food.id, 650000)]);
      expect(await rowsOf(_nov), hasLength(1));
    });
  });

  group('copy from an earlier month', () {
    Future<void> octoberBudget() async {
      await budgets.setLimit(_oct, food.id, const Money(650000));
      await budgets.setLimit(_oct, transport.id, const Money(300000));
      await budgets.setLimit(_oct, home.id, const Money(800000));
    }

    test('nothing to copy when no earlier month has limits', () async {
      expect(await budgets.copyPreviousIfEmpty(_nov), const NoBudgetToCopy());
      expect(await rowsOf(_nov), isEmpty);
    });

    test('copies the previous month with the same amounts', () async {
      await octoberBudget();

      final result = await budgets.copyPreviousIfEmpty(_nov);

      expect(result, BudgetCopied(from: _oct, count: 3));
      expect(await limitsOf(_nov), [
        (food.id, 650000),
        (transport.id, 300000),
        (home.id, 800000),
      ]);
      // The source month is untouched.
      expect(await limitsOf(_oct), hasLength(3));
    });

    test('skips an empty month: December copies October', () async {
      await octoberBudget();

      final result = await budgets.copyPreviousIfEmpty(YearMonth(2026, 12));

      expect(result, BudgetCopied(from: _oct, count: 3));
      expect(await rowsOf(_nov), isEmpty);
    });

    test('across the year: 2027-01 copies 2026-12', () async {
      await budgets.setLimit(YearMonth(2026, 12), food.id, const Money(1000));
      await octoberBudget();

      final result = await budgets.copyPreviousIfEmpty(YearMonth(2027, 1));

      expect(result, BudgetCopied(from: YearMonth(2026, 12), count: 1));
      expect(await limitsOf(YearMonth(2027, 1)), [(food.id, 1000)]);
    });

    test('never copies twice', () async {
      await octoberBudget();
      await budgets.copyPreviousIfEmpty(_nov);

      expect(await budgets.copyPreviousIfEmpty(_nov), const BudgetAlreadySet());
      expect(await rowsOf(_nov), hasLength(3));
    });

    test('two copies at the same time still write once', () async {
      await octoberBudget();

      final results = await Future.wait([
        budgets.copyPreviousIfEmpty(_nov),
        budgets.copyPreviousIfEmpty(_nov),
      ]);

      expect(results, contains(const BudgetAlreadySet()));
      expect(await rowsOf(_nov), hasLength(3));
    });

    test('a month with one limit gets none of the missing ones', () async {
      await octoberBudget();
      await budgets.setLimit(_nov, food.id, const Money(1));

      expect(await budgets.copyPreviousIfEmpty(_nov), const BudgetAlreadySet());
      expect(await limitsOf(_nov), [(food.id, 1)]);
    });

    test('a month emptied on purpose is not filled again', () async {
      await octoberBudget();
      await budgets.copyPreviousIfEmpty(_nov);
      await budgets.saveLimits(_nov, {
        food.id: null,
        transport.id: null,
        home.id: null,
      });

      expect(await budgets.copyPreviousIfEmpty(_nov), const BudgetAlreadySet());
      expect(await month(_nov), isEmpty);
    });

    test('archived and deleted categories are left out', () async {
      await octoberBudget();
      await categories.archive(transport.id);
      await budgets.removeLimit(_oct, home.id);

      final result = await budgets.copyPreviousIfEmpty(_nov);

      expect(result, BudgetCopied(from: _oct, count: 1));
      expect(await limitsOf(_nov), [(food.id, 650000)]);
    });

    test('a source with only archived categories copies nothing', () async {
      await budgets.setLimit(_oct, food.id, const Money(1000));
      await categories.archive(food.id);

      expect(await budgets.copyPreviousIfEmpty(_nov), const NoBudgetToCopy());
      expect(await rowsOf(_nov), isEmpty);
    });
  });
}
