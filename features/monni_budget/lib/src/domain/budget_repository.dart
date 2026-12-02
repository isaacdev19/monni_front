import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_copy_result.dart';
import 'package:monni_budget/src/domain/budget_failure.dart';
import 'package:monni_budget/src/domain/budget_limit.dart';

/// Reads and writes the monthly limits. Screens use it, never the
/// database.
///
/// Writes throw a [BudgetFailure] when a rule rejects them.
abstract interface class BudgetRepository {
  /// Limits of [month] that are not deleted, oldest first.
  Stream<List<BudgetLimit>> watchMonth(YearMonth month);

  /// Creates or updates the limit of [categoryId] in [month].
  ///
  /// Throws [BudgetLimitInvalid], [BudgetCategoryNotFound],
  /// [BudgetCategoryNotExpense] or [BudgetCategoryArchived].
  Future<BudgetLimit> setLimit(YearMonth month, String categoryId, Money limit);

  /// Removes the limit of [categoryId] in [month] (soft delete): the
  /// category has no limit that month. Does nothing when it had none.
  Future<void> removeLimit(YearMonth month, String categoryId);

  /// Saves «Editar topes» at once: a value sets that limit, null removes
  /// it. All or nothing: any failure leaves [month] as it was.
  Future<void> saveLimits(YearMonth month, Map<String, Money?> limits);

  /// Copies the latest earlier month with limits into [month], only if
  /// [month] never had any (a month emptied on purpose stays empty).
  /// Archived and deleted categories are left out. Safe to call again.
  Future<BudgetCopyResult> copyPreviousIfEmpty(YearMonth month);
}
