import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);
final _today = LocalDate(2026, 11, 15);

void main() {
  late MonniDatabase db;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;
  late DriftBudgetRepository budgets;
  late WatchBudgetOverview watch;
  late Category food;
  late Category home;
  late Category health;
  late Category salary;

  setUp(() async {
    db = openTestDatabase();
    final clock = steppingClock();
    categories = DriftCategoryRepository(db, now: clock);
    transactions = DriftTransactionRepository(
      db,
      categories: categories,
      now: clock,
    );
    budgets = DriftBudgetRepository(db, categories: categories, now: clock);
    // The same wiring as app: real repositories behind plain streams.
    watch = watchBudgetOverviewFrom(
      budgets: budgets,
      transactions: transactions,
      categories: categories,
    );
    Future<Category> expense(String name, CategoryIcon icon) =>
        categories.create(name: name, kind: EntryKind.expense, icon: icon);
    food = await expense('Alimentación', CategoryIcon.cart);
    home = await expense('Hogar', CategoryIcon.house);
    health = await expense('Salud', CategoryIcon.heart);
    salary = await categories.create(
      name: 'Salario',
      kind: EntryKind.income,
      icon: CategoryIcon.banknote,
    );
  });

  Future<Transaction> spend(Category category, int pesos, String date) =>
      transactions.create(
        TransactionInput(
          kind: category.kind,
          amount: Money(pesos),
          categoryId: category.id,
          date: LocalDate.parse(date),
        ),
      );

  Future<BudgetOverview> overview([YearMonth? month, LocalDate? today]) =>
      watch(month ?? _nov, today ?? _today).first;

  test('only this month\'s expenses count', () async {
    await budgets.setLimit(_nov, food.id, const Money(650000));
    await spend(food, 100000, '2026-11-10');
    await spend(food, 999999, '2026-10-31');
    await spend(food, 888888, '2026-12-01');

    final result = await overview();

    expect(result.state, BudgetOverviewState.active);
    expect(result.summary.spent, const Money(100000));
    expect(result.categories.single.displayPercent, 15);
  });

  test('deleted expenses and deleted limits do not count', () async {
    await budgets.setLimit(_nov, food.id, const Money(650000));
    await budgets.setLimit(_nov, home.id, const Money(800000));
    await spend(food, 100000, '2026-11-10');
    final gone = await spend(food, 500000, '2026-11-11');
    await transactions.delete(gone.id);
    await spend(home, 40000, '2026-11-12');
    await budgets.removeLimit(_nov, home.id);

    final result = await overview();

    expect(result.summary.spent, const Money(100000));
    expect(result.summary.limit, const Money(650000));
    // Without its limit, Hogar's spending moves to «sin tope».
    expect(result.unlimited, [
      UnlimitedSpending(categoryId: home.id, spent: const Money(40000)),
    ]);
  });

  test('incomes do not count', () async {
    await budgets.setLimit(_nov, food.id, const Money(650000));
    await spend(food, 100000, '2026-11-10');
    await spend(salary, 3800000, '2026-11-01');

    final result = await overview();

    expect(result.summary.spent, const Money(100000));
    expect(result.unlimited, isEmpty);
  });

  test('spending without a limit is apart and out of the summary', () async {
    await budgets.setLimit(_nov, food.id, const Money(650000));
    await spend(food, 100000, '2026-11-10');
    await spend(health, 85000, '2026-11-12');

    final result = await overview();

    expect(result.summary.spent, const Money(100000));
    expect(result.unlimited.single.spent, const Money(85000));
  });

  test('across the year: January copies December on listen', () async {
    await budgets.setLimit(YearMonth(2026, 12), food.id, const Money(500000));
    await spend(food, 70000, '2026-12-31');

    final result = await overview(YearMonth(2027, 1), LocalDate(2027, 1, 1));

    expect(result.state, BudgetOverviewState.copied);
    expect(result.copiedFrom, YearMonth(2026, 12));
    expect(result.summary.limit, const Money(500000));
    // The spending of December 31 stays in December.
    expect(result.summary.spent, Money.zero);
    expect(result.summary.displayPercent, 0);
  });

  test('the copy happens once: the next time the month is active', () async {
    await budgets.setLimit(YearMonth(2026, 10), food.id, const Money(1000));

    expect((await overview()).state, BudgetOverviewState.copied);
    expect((await overview()).state, BudgetOverviewState.active);
    expect(await budgets.watchMonth(_nov).first, hasLength(1));
  });

  test('a past month is not filled: no budget', () async {
    await budgets.setLimit(YearMonth(2026, 9), food.id, const Money(1000));

    final result = await overview(YearMonth(2026, 10));

    expect(result.state, BudgetOverviewState.noBudget);
    expect(await budgets.watchMonth(YearMonth(2026, 10)).first, isEmpty);
  });

  test('no limit anywhere: no budget', () async {
    await spend(food, 1000, '2026-11-10');

    final result = await overview();

    expect(result.state, BudgetOverviewState.noBudget);
    expect(result.unlimited.single.categoryId, food.id);
  });

  test('emits again on a new expense and on a changed limit', () async {
    await budgets.setLimit(_nov, food.id, const Money(100000));
    final percents = watch(
      _nov,
      _today,
    ).map((o) => o.categories.single.displayPercent);
    final expectation = expectLater(percents, emitsInOrder([0, 50, 25]));

    await pumpEventQueue();
    await spend(food, 50000, '2026-11-10');
    await pumpEventQueue();
    await budgets.setLimit(_nov, food.id, const Money(200000));

    await expectation;
  });

  test(
    'an archived category with a limit and spending is still shown',
    () async {
      await budgets.setLimit(_nov, food.id, const Money(100000));
      await spend(food, 120000, '2026-11-10');
      await categories.archive(food.id);

      final result = await overview();

      expect(result.categories.single.categoryId, food.id);
      expect(result.categories.single.status, BudgetStatus.exceeded);
      expect(result.alerts.single.overBy, const Money(20000));
    },
  );

  test('spending is summed by category in whole pesos', () {
    expect(
      WatchBudgetOverview.spentByCategory([
        (categoryId: 'food', amount: const Money(100)),
        (categoryId: 'home', amount: const Money(7)),
        (categoryId: 'food', amount: const Money(Money.maxPesos - 100)),
      ]),
      {'food': const Money(Money.maxPesos), 'home': const Money(7)},
    );
    expect(WatchBudgetOverview.spentByCategory(const []), isEmpty);
  });
}
