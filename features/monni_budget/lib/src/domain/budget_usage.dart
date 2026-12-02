import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_status.dart';

/// What a category with a limit spent this month against that limit.
///
/// Built with [BudgetUsage.of], which returns null for a limit of zero or
/// less: such a category is treated as one without a limit.
final class BudgetUsage {
  const BudgetUsage._({
    required this.categoryId,
    required this.spent,
    required this.limit,
  });

  /// The usage of [categoryId], or null when [limit] is not greater than
  /// zero (it can never be saved that way, but nothing here divides by it).
  static BudgetUsage? of({
    required String categoryId,
    required Money spent,
    required Money limit,
  }) {
    assert(!spent.isNegative, 'Expenses always add up to zero or more.');
    if (!limit.isPositive) return null;
    return BudgetUsage._(categoryId: categoryId, spent: spent, limit: limit);
  }

  /// The category this usage belongs to.
  final String categoryId;

  /// Spent this month. Zero or more.
  final Money spent;

  /// The month's limit. Greater than zero.
  final Money limit;

  /// Normal, near the limit or exceeded.
  BudgetStatus get status => BudgetStatus.of(spent, limit);

  /// How much over the limit, for «superó su tope por $ 30.000»; zero
  /// unless exceeded.
  Money get overBy =>
      status == BudgetStatus.exceeded ? spent - limit : Money.zero;

  /// What is left before the limit. Negative once exceeded.
  Money get remaining => limit - spent;

  /// Whole percentage shown for this category; see
  /// [BudgetStatus.displayPercentOf].
  int get displayPercent => BudgetStatus.displayPercentOf(spent, limit);

  @override
  bool operator ==(Object other) =>
      other is BudgetUsage &&
      other.categoryId == categoryId &&
      other.spent == spent &&
      other.limit == limit;

  @override
  int get hashCode => Object.hash(categoryId, spent, limit);

  @override
  String toString() =>
      'BudgetUsage($categoryId, spent ${spent.pesos}, limit ${limit.pesos})';
}
