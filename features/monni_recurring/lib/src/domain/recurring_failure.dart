import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';

/// Why a recurring item operation was rejected.
sealed class RecurringFailure implements Exception {
  const RecurringFailure();
}

/// The item breaks one or more rules; see [RecurringRules.check].
final class RecurringItemInvalid extends RecurringFailure {
  /// Creates the failure with every [problems] found.
  RecurringItemInvalid(Set<RecurringProblem> problems)
    : assert(problems.isNotEmpty, 'An invalid item has a problem.'),
      problems = Set.unmodifiable(problems);

  /// Everything that is wrong, all at once.
  final Set<RecurringProblem> problems;

  @override
  String toString() =>
      'RecurringItemInvalid(${problems.map((p) => p.name).join(', ')})';
}

/// The item does not exist or was deleted.
final class RecurringItemNotFound extends RecurringFailure {
  /// Creates the failure for [id].
  const RecurringItemNotFound(this.id);

  /// The item that was not found.
  final String id;

  @override
  String toString() => 'RecurringItemNotFound($id)';
}

/// The category does not exist or was deleted.
final class RecurringCategoryNotFound extends RecurringFailure {
  /// Creates the failure for [categoryId].
  const RecurringCategoryNotFound(this.categoryId);

  /// The category that was not found.
  final String categoryId;

  @override
  String toString() => 'RecurringCategoryNotFound($categoryId)';
}

/// The category is an income one: fixed items are expenses in the MVP.
final class RecurringCategoryNotExpense extends RecurringFailure {
  /// Creates the failure for [categoryId].
  const RecurringCategoryNotExpense(this.categoryId);

  /// The income category.
  final String categoryId;

  @override
  String toString() => 'RecurringCategoryNotExpense($categoryId)';
}

/// The category is archived: new items cannot use it, and an item cannot
/// switch to it. An item that already had it keeps it.
final class RecurringCategoryArchived extends RecurringFailure {
  /// Creates the failure for [categoryId].
  const RecurringCategoryArchived(this.categoryId);

  /// The archived category.
  final String categoryId;

  @override
  String toString() => 'RecurringCategoryArchived($categoryId)';
}

/// The amount paid is zero, negative or above `Money.maxPesos`.
final class RecurringPaymentAmountInvalid extends RecurringFailure {
  /// Creates the failure for [amount].
  const RecurringPaymentAmountInvalid(this.amount);

  /// The rejected amount.
  final Money amount;

  @override
  String toString() => 'RecurringPaymentAmountInvalid(${amount.pesos})';
}

/// The item cannot be paid in that month: it is paused, out of its range,
/// or the month has not started yet.
final class RecurringNotDueInMonth extends RecurringFailure {
  /// Creates the failure for [itemId] in [month].
  const RecurringNotDueInMonth(this.itemId, this.month);

  /// The item.
  final String itemId;

  /// The month it was paid in.
  final YearMonth month;

  @override
  String toString() => 'RecurringNotDueInMonth($itemId, $month)';
}
