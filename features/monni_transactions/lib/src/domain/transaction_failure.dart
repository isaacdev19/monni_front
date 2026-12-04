import 'package:core/core.dart';

/// Why a transaction operation was rejected.
sealed class TransactionFailure implements Exception {
  const TransactionFailure();
}

/// What is wrong with an amount.
enum AmountProblem {
  /// Zero or negative.
  tooSmall,

  /// Above `Money.maxPesos`.
  tooLarge,
}

/// The amount is out of range.
final class TransactionAmountInvalid extends TransactionFailure {
  /// Creates the failure for [problem].
  const TransactionAmountInvalid(this.problem);

  /// What is wrong with the amount.
  final AmountProblem problem;

  @override
  String toString() => 'TransactionAmountInvalid(${problem.name})';
}

/// The note is longer than `TransactionRules.maxNoteLength`.
final class TransactionNoteTooLong extends TransactionFailure {
  /// Creates the failure.
  const TransactionNoteTooLong();

  @override
  String toString() => 'TransactionNoteTooLong()';
}

/// The category does not exist or was deleted.
final class TransactionCategoryNotFound extends TransactionFailure {
  /// Creates the failure for [categoryId].
  const TransactionCategoryNotFound(this.categoryId);

  /// The category that was not found.
  final String categoryId;

  @override
  String toString() => 'TransactionCategoryNotFound($categoryId)';
}

/// The category is for the other kind (expense versus income).
final class TransactionCategoryKindMismatch extends TransactionFailure {
  /// Creates the failure for [categoryId].
  const TransactionCategoryKindMismatch(this.categoryId);

  /// The category of the other kind.
  final String categoryId;

  @override
  String toString() => 'TransactionCategoryKindMismatch($categoryId)';
}

/// The category is archived: it is not offered for new transactions.
final class TransactionCategoryArchived extends TransactionFailure {
  /// Creates the failure for [categoryId].
  const TransactionCategoryArchived(this.categoryId);

  /// The archived category.
  final String categoryId;

  @override
  String toString() => 'TransactionCategoryArchived($categoryId)';
}

/// The recurring item does not exist or was deleted.
final class TransactionRecurringItemNotFound extends TransactionFailure {
  /// Creates the failure for [recurringItemId].
  const TransactionRecurringItemNotFound(this.recurringItemId);

  /// The recurring item that was not found.
  final String recurringItemId;

  @override
  String toString() => 'TransactionRecurringItemNotFound($recurringItemId)';
}

/// No transaction has that id, or it was deleted.
final class TransactionNotFound extends TransactionFailure {
  /// Creates the failure for [id].
  const TransactionNotFound(this.id);

  /// The id that was not found.
  final String id;

  @override
  String toString() => 'TransactionNotFound($id)';
}

/// The recurring item already has a live payment in that month: there is
/// one payment per item and month.
final class TransactionRecurringAlreadyPaid extends TransactionFailure {
  /// Creates the failure for [recurringItemId] in [month].
  const TransactionRecurringAlreadyPaid(this.recurringItemId, this.month);

  /// The recurring item.
  final String recurringItemId;

  /// The month it is already paid in.
  final YearMonth month;

  @override
  String toString() =>
      'TransactionRecurringAlreadyPaid($recurringItemId, $month)';
}

/// An update tried to turn an expense into an income or the other way
/// around: the kind of a saved transaction never changes.
final class TransactionKindChanged extends TransactionFailure {
  /// Creates the failure for the transaction [id].
  const TransactionKindChanged(this.id);

  /// The transaction whose kind was kept.
  final String id;

  @override
  String toString() => 'TransactionKindChanged($id)';
}

/// An update tried to move the payment of a recurring item to another
/// month. A payment only changes its day within its month: paying another
/// month is undoing it and paying there.
final class TransactionPaymentMonthChanged extends TransactionFailure {
  /// Creates the failure for the payment [id] of [month].
  const TransactionPaymentMonthChanged(this.id, this.month);

  /// The payment.
  final String id;

  /// The month it pays, which it keeps.
  final YearMonth month;

  @override
  String toString() => 'TransactionPaymentMonthChanged($id, $month)';
}
