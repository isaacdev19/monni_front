import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_copy_result.dart';
import 'package:monni_budget/src/domain/budget_repository.dart';

/// Applies «month without budget → copy the previous one» when the budget
/// screen opens a month.
///
/// Only the current month or a future one is filled: a past month shows
/// what it had and is never filled afterwards.
final class PrepareMonthBudget {
  /// Creates the use case over [_budgets].
  const PrepareMonthBudget(this._budgets);

  final BudgetRepository _budgets;

  /// Prepares [month], seen on [today]. Safe to call every time.
  Future<BudgetCopyResult> call(YearMonth month, LocalDate today) async {
    if (month.compareTo(today.yearMonth) < 0) return const BudgetAlreadySet();
    return _budgets.copyPreviousIfEmpty(month);
  }
}
