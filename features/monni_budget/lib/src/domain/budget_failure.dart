import 'package:core/core.dart';

/// Why a budget operation was rejected.
sealed class BudgetFailure implements Exception {
  const BudgetFailure();
}

/// The limit is zero, negative or above `Money.maxPesos`.
final class BudgetLimitInvalid extends BudgetFailure {
  /// Creates the failure for [limit].
  const BudgetLimitInvalid(this.limit);

  /// The rejected limit.
  final Money limit;

  @override
  String toString() => 'BudgetLimitInvalid(${limit.pesos})';
}

/// The category does not exist or was deleted.
final class BudgetCategoryNotFound extends BudgetFailure {
  /// Creates the failure for [categoryId].
  const BudgetCategoryNotFound(this.categoryId);

  /// The category that was not found.
  final String categoryId;

  @override
  String toString() => 'BudgetCategoryNotFound($categoryId)';
}

/// The category is an income one: only expenses have limits.
final class BudgetCategoryNotExpense extends BudgetFailure {
  /// Creates the failure for [categoryId].
  const BudgetCategoryNotExpense(this.categoryId);

  /// The income category.
  final String categoryId;

  @override
  String toString() => 'BudgetCategoryNotExpense($categoryId)';
}

/// The category is archived: its limit cannot be set or changed.
final class BudgetCategoryArchived extends BudgetFailure {
  /// Creates the failure for [categoryId].
  const BudgetCategoryArchived(this.categoryId);

  /// The archived category.
  final String categoryId;

  @override
  String toString() => 'BudgetCategoryArchived($categoryId)';
}

/// Rules a limit must follow before it reaches the database.
abstract final class BudgetRules {
  /// Throws [BudgetLimitInvalid] unless `0 < limit ≤ Money.maxPesos`.
  static void checkLimit(Money limit) {
    if (!limit.isPositive || limit.pesos > Money.maxPesos) {
      throw BudgetLimitInvalid(limit);
    }
  }
}
