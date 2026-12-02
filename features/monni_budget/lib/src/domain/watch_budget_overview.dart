import 'dart:async';

import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_copy_result.dart';
import 'package:monni_budget/src/domain/budget_limit.dart';
import 'package:monni_budget/src/domain/budget_overview.dart';
import 'package:monni_budget/src/domain/budget_repository.dart';
import 'package:monni_budget/src/domain/prepare_month_budget.dart';

/// One expense of the month: its category and amount.
typedef CategoryExpense = ({String categoryId, Money amount});

/// The month's expenses (not deleted, no incomes) as they change.
typedef WatchMonthExpenses = Stream<List<CategoryExpense>> Function(
  YearMonth month,
);

/// The expense category ids, archived ones included, in their order.
typedef WatchExpenseCategoryOrder = Stream<List<String>> Function();

/// Watches a month's [BudgetOverview] for the budget screen.
///
/// On listen it prepares the month once (it copies an earlier budget when
/// that rule applies), then emits on every change of the limits, the
/// month's expenses or the category order.
///
/// Pure Dart: the expenses and the order come in as plain streams, so this
/// knows nothing of the transactions or categories features. The data
/// layer wires them (`watchBudgetOverviewFrom`).
final class WatchBudgetOverview {
  /// Creates the use case.
  const WatchBudgetOverview({
    required this._budgets,
    required this._monthExpenses,
    required this._categoryOrder,
  });

  final BudgetRepository _budgets;
  final WatchMonthExpenses _monthExpenses;
  final WatchExpenseCategoryOrder _categoryOrder;

  /// The overview of [month], seen on [today].
  Stream<BudgetOverview> call(YearMonth month, LocalDate today) async* {
    final copy = await PrepareMonthBudget(_budgets)(month, today);
    yield* combineLatest3(
      _budgets.watchMonth(month),
      _monthExpenses(month).map(spentByCategory),
      _categoryOrder(),
      (
        List<BudgetLimit> limits,
        Map<String, Money> spent,
        List<String> order,
      ) => BudgetOverview.from(
        month: month,
        limits: limits,
        spentByCategory: spent,
        categoryOrder: order,
        copy: copy is BudgetCopied ? copy : null,
      ),
    ).distinct();
  }

  /// What each category spent, in whole pesos.
  static Map<String, Money> spentByCategory(List<CategoryExpense> expenses) {
    final byCategory = <String, List<Money>>{};
    for (final expense in expenses) {
      (byCategory[expense.categoryId] ??= []).add(expense.amount);
    }
    return {
      for (final MapEntry(key: id, value: amounts) in byCategory.entries)
        id: Money.sum(amounts),
    };
  }
}
