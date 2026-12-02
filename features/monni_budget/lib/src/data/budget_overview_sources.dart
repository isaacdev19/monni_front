import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_repository.dart';
import 'package:monni_budget/src/domain/watch_budget_overview.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// Builds [WatchBudgetOverview] on the transactions and categories
/// features, through their public APIs only.
///
/// The month's expenses come from [TransactionRepository.watchMonth] with
/// the expenses filter, which leaves out deleted rows, other months and
/// incomes. The order is every expense category, archived ones included.
WatchBudgetOverview watchBudgetOverviewFrom({
  required BudgetRepository budgets,
  required TransactionRepository transactions,
  required CategoryRepository categories,
}) => WatchBudgetOverview(
  budgets: budgets,
  monthExpenses: (month) => transactions
      .watchMonth(month, filter: TransactionFilter.expenses)
      .map(
        (list) => [
          for (final expense in list)
            (categoryId: expense.categoryId, amount: expense.amount),
        ],
      ),
  categoryOrder: () => categories
      .watchCategories(EntryKind.expense, includeArchived: true)
      .map((list) => [for (final category in list) category.id]),
);
