import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

/// Records the months it was asked to fill and answers [result].
final class _FakeBudgets implements BudgetRepository {
  _FakeBudgets(this.result);

  final BudgetCopyResult result;
  final List<YearMonth> copied = [];

  @override
  Future<BudgetCopyResult> copyPreviousIfEmpty(YearMonth month) async {
    copied.add(month);
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final today = LocalDate(2026, 11, 4);
  final copied = BudgetCopied(from: YearMonth(2026, 10), count: 3);

  test('the current month is prepared', () async {
    final budgets = _FakeBudgets(copied);

    final result = await PrepareMonthBudget(budgets)(
      YearMonth(2026, 11),
      today,
    );

    expect(result, copied);
    expect(budgets.copied, [YearMonth(2026, 11)]);
  });

  test('a future month is prepared', () async {
    final budgets = _FakeBudgets(const NoBudgetToCopy());

    final result = await PrepareMonthBudget(budgets)(YearMonth(2027, 1), today);

    expect(result, const NoBudgetToCopy());
    expect(budgets.copied, [YearMonth(2027, 1)]);
  });

  test('a past month is never filled afterwards', () async {
    final budgets = _FakeBudgets(copied);

    final result = await PrepareMonthBudget(budgets)(
      YearMonth(2026, 10),
      today,
    );

    expect(result, const BudgetAlreadySet());
    expect(budgets.copied, isEmpty);
  });

  test('on January 1, last December is past', () async {
    final budgets = _FakeBudgets(copied);

    await PrepareMonthBudget(budgets)(
      YearMonth(2026, 12),
      LocalDate(2027, 1, 1),
    );

    expect(budgets.copied, isEmpty);
  });
}
