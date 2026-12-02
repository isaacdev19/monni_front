import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

BudgetUsage _usage(String id, int spent, int limit) =>
    BudgetUsage.of(categoryId: id, spent: Money(spent), limit: Money(limit))!;

void main() {
  test('Figma 11:403: 1.709.000 of 2.500.000 is normal, 68 %, 791.000 '
      'left', () {
    final summary = BudgetSummary.of([
      _usage('food', 452000, 650000),
      _usage('transport', 273000, 300000),
      _usage('fun', 380000, 350000),
      _usage('home', 400000, 800000),
      _usage('school', 204000, 400000),
    ]);

    expect(summary.spent, const Money(1709000));
    expect(summary.limit, const Money(2500000));
    expect(summary.available, const Money(791000));
    expect(summary.status, BudgetStatus.normal);
    expect(summary.displayPercent, 68);
    expect(summary.hasBudget, isTrue);
  });

  test('over the whole budget: 2.800.000 of 2.500.000 is exceeded, 112 %, '
      '−300.000 left', () {
    final summary = BudgetSummary.of([
      _usage('food', 1500000, 1000000),
      _usage('home', 1300000, 1500000),
    ]);

    expect(summary.status, BudgetStatus.exceeded);
    expect(summary.displayPercent, 112);
    expect(summary.available, const Money(-300000));
  });

  test('one category over does not make the whole budget exceeded', () {
    final summary = BudgetSummary.of([
      _usage('fun', 380000, 350000),
      _usage('home', 100000, 800000),
    ]);

    expect(summary.status, BudgetStatus.normal);
    expect(summary.alerts.single.categoryId, 'fun');
  });

  test('the whole budget near its limit uses the same 85 % rule', () {
    final summary = BudgetSummary.of([
      _usage('food', 425000, 500000),
      _usage('home', 425000, 500000),
    ]);

    expect(summary.status, BudgetStatus.nearLimit);
    expect(summary.displayPercent, 85);
  });

  test('no category with a limit: empty, no status, 0 %', () {
    final summary = BudgetSummary.of(const []);

    expect(summary, BudgetSummary.empty);
    expect(summary.hasBudget, isFalse);
    expect(summary.status, isNull);
    expect(summary.displayPercent, 0);
    expect(summary.available, Money.zero);
    expect(summary.alerts, isEmpty);
  });

  test('alerts: exceeded first, then the larger share; normal ones left '
      'out', () {
    final summary = BudgetSummary.of([
      _usage('near-86', 86, 100),
      _usage('normal', 10, 100),
      _usage('over-109', 380000, 350000),
      _usage('near-91', 273000, 300000),
      _usage('over-150', 150, 100),
    ]);

    expect(summary.alerts.map((u) => u.categoryId), [
      'over-150',
      'over-109',
      'near-91',
      'near-86',
    ]);
    expect(summary.alerts.first.overBy, const Money(50));
  });

  test('alerts cannot be changed from outside', () {
    final summary = BudgetSummary.of([_usage('over', 2, 1)]);

    expect(() => summary.alerts.add(_usage('x', 1, 1)), throwsUnsupportedError);
  });

  test('equality and toString', () {
    final a = BudgetSummary.of([_usage('food', 1000, 2000)]);
    final b = BudgetSummary.of([_usage('food', 1000, 2000)]);

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.toString(), 'BudgetSummary(spent 1000, limit 2000, 0 alerts)');
  });
}
