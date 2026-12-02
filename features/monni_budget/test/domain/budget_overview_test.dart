import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

final _nov = YearMonth(2026, 11);
final _created = DateTime.utc(2026, 11);

BudgetLimit _limit(String categoryId, int pesos) => BudgetLimit(
  id: 'limit-$categoryId',
  month: _nov,
  categoryId: categoryId,
  limit: Money(pesos),
  createdAt: _created,
  updatedAt: _created,
);

const _order = ['food', 'transport', 'fun', 'home', 'school', 'health'];

/// Figma 11:399: five categories with a limit, 2.500.000 in all.
final _figmaLimits = [
  _limit('food', 650000),
  _limit('transport', 300000),
  _limit('fun', 350000),
  _limit('home', 800000),
  _limit('school', 400000),
];

const _figmaSpent = {
  'food': Money(452000),
  'transport': Money(273000),
  'fun': Money(380000),
  'home': Money(400000),
  'school': Money(204000),
};

BudgetOverview _overview({
  List<BudgetLimit>? limits,
  Map<String, Money> spent = _figmaSpent,
  List<String> order = _order,
  BudgetCopyResult? copy,
}) => BudgetOverview.from(
  month: _nov,
  limits: limits ?? _figmaLimits,
  spentByCategory: spent,
  categoryOrder: order,
  copy: copy,
);

List<(String, int, BudgetStatus)> _rows(BudgetOverview overview) => [
  for (final usage in overview.categories)
    (usage.categoryId, usage.displayPercent, usage.status),
];

void main() {
  test('a normal month (Figma 11:399)', () {
    final overview = _overview();

    expect(overview.state, BudgetOverviewState.active);
    expect(overview.copiedFrom, isNull);
    final summary = overview.summary;
    expect(summary.limit, const Money(2500000));
    expect(summary.spent, const Money(1709000));
    expect(summary.available, const Money(791000));
    expect(summary.displayPercent, 68);
    expect(summary.status, BudgetStatus.normal);
    expect(_rows(overview), [
      ('food', 69, BudgetStatus.normal),
      ('transport', 91, BudgetStatus.nearLimit),
      ('fun', 109, BudgetStatus.exceeded),
      ('home', 50, BudgetStatus.normal),
      ('school', 51, BudgetStatus.normal),
    ]);
    expect(overview.alerts.map((u) => u.categoryId), ['fun', 'transport']);
    expect(overview.alerts.first.overBy, const Money(30000));
    expect(overview.unlimited, isEmpty);
  });

  test('exactly 85 % is near the limit and raises a yellow alert', () {
    final overview = _overview(
      limits: [_limit('food', 650000)],
      spent: const {'food': Money(552500)},
    );

    expect(_rows(overview), [('food', 85, BudgetStatus.nearLimit)]);
    expect(overview.alerts.single.status, BudgetStatus.nearLimit);
  });

  test('over its limit: 380.000 of 350.000 is 109 %, over by 30.000', () {
    final overview = _overview(
      limits: [_limit('fun', 350000)],
      spent: const {'fun': Money(380000)},
    );

    final fun = overview.categories.single;
    expect(fun.status, BudgetStatus.exceeded);
    expect(fun.displayPercent, 109);
    expect(fun.overBy, const Money(30000));
  });

  test('spending without a limit is listed apart and does not count', () {
    final overview = _overview(
      spent: {..._figmaSpent, 'health': const Money(85000)},
    );

    expect(overview.unlimited, [
      const UnlimitedSpending(categoryId: 'health', spent: Money(85000)),
    ]);
    expect(overview.summary.spent, const Money(1709000));
    expect(
      overview.categories.map((u) => u.categoryId),
      isNot(contains('health')),
    );
  });

  test(
    'a limit without spending is 0 %, normal, with the whole limit left',
    () {
      final overview = _overview(spent: {..._figmaSpent}..remove('home'));

      final home = overview.categories.firstWhere(
        (u) => u.categoryId == 'home',
      );
      expect(home.spent, Money.zero);
      expect(home.displayPercent, 0);
      expect(home.status, BudgetStatus.normal);
      expect(home.remaining, const Money(800000));
    },
  );

  test('no limit at all: no budget, empty summary, spending still listed', () {
    final overview = _overview(
      limits: const [],
      spent: const {'food': Money(50000)},
    );

    expect(overview.state, BudgetOverviewState.noBudget);
    expect(overview.summary, BudgetSummary.empty);
    expect(overview.summary.status, isNull);
    expect(overview.summary.displayPercent, 0);
    expect(overview.categories, isEmpty);
    expect(overview.alerts, isEmpty);
    expect(overview.unlimited.single.categoryId, 'food');
  });

  test('a negative available and more than 100 % of the total', () {
    final overview = _overview(
      limits: [_limit('food', 1000000), _limit('home', 1500000)],
      spent: const {'food': Money(1500000), 'home': Money(1300000)},
    );

    expect(overview.summary.spent, const Money(2800000));
    expect(overview.summary.available, const Money(-300000));
    expect(overview.summary.displayPercent, 112);
    expect(overview.summary.status, BudgetStatus.exceeded);
  });

  test('a new month just copied, nothing spent: all at 0 %', () {
    final overview = _overview(
      spent: const {},
      copy: BudgetCopied(from: YearMonth(2026, 10), count: 5),
    );

    expect(overview.state, BudgetOverviewState.copied);
    expect(overview.copiedFrom, YearMonth(2026, 10));
    expect(overview.summary.displayPercent, 0);
    expect(overview.summary.available, const Money(2500000));
    expect(overview.categories.map((u) => u.displayPercent), everyElement(0));
    expect(overview.alerts, isEmpty);
  });

  test('a copy result that is not a copy leaves the month active', () {
    expect(
      _overview(copy: const BudgetAlreadySet()).state,
      BudgetOverviewState.active,
    );
    expect(
      _overview(limits: const [], copy: const NoBudgetToCopy()).state,
      BudgetOverviewState.noBudget,
    );
  });

  test('rows follow the category order, not the order of the limits', () {
    final overview = _overview(
      limits: _figmaLimits.reversed.toList(),
      spent: {..._figmaSpent, 'health': const Money(1), 'zz': const Money(2)},
    );

    expect(overview.categories.map((u) => u.categoryId), [
      'food',
      'transport',
      'fun',
      'home',
      'school',
    ]);
    expect(overview.unlimited.map((u) => u.categoryId), ['health', 'zz']);
  });

  test('a category missing from the order goes last, by id', () {
    final overview = _overview(
      limits: [
        _limit('food', 1000),
        _limit('b-old', 1000),
        _limit('a-old', 1000),
      ],
      spent: const {},
    );

    expect(overview.categories.map((u) => u.categoryId), [
      'food',
      'a-old',
      'b-old',
    ]);
  });

  test('an archived category with a limit and spending shows and counts', () {
    // Archived categories stay in the order (includeArchived), so nothing
    // here tells them apart: they are listed and counted like any other.
    final overview = _overview(
      limits: [_limit('archived', 100000)],
      spent: const {'archived': Money(120000)},
      order: const ['archived'],
    );

    expect(overview.categories.single.status, BudgetStatus.exceeded);
    expect(overview.summary.spent, const Money(120000));
  });

  test('equality, lists and toString', () {
    expect(_overview(), _overview());
    expect(_overview().hashCode, _overview().hashCode);
    expect(_overview(), isNot(_overview(spent: const {})));
    expect(
      () => _overview().categories.add(_overview().categories.first),
      throwsUnsupportedError,
    );
    expect(
      _overview().toString(),
      'BudgetOverview(2026-11, active, 5 limits, 0 without)',
    );
  });
}
