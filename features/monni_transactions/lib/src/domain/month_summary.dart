import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/transaction.dart';

/// Income, expenses and what is left in a month.
final class MonthSummary {
  /// Creates the summary.
  const MonthSummary({required this.income, required this.expenses});

  /// Adds up [transactions] by kind. Soft-deleted ones are ignored.
  factory MonthSummary.fromTransactions(Iterable<Transaction> transactions) {
    var income = 0;
    var expenses = 0;
    for (final transaction in transactions) {
      if (transaction.isDeleted) continue;
      switch (transaction.kind) {
        case EntryKind.income:
          income += transaction.amount.pesos;
        case EntryKind.expense:
          expenses += transaction.amount.pesos;
      }
    }
    return MonthSummary(income: Money(income), expenses: Money(expenses));
  }

  /// A month with no transactions.
  static const MonthSummary empty = MonthSummary(
    income: Money.zero,
    expenses: Money.zero,
  );

  /// Total income.
  final Money income;

  /// Total expenses.
  final Money expenses;

  /// Month available: income minus expenses. Negative when the month
  /// spent more than it earned.
  Money get available => income - expenses;

  /// Whether the month has any transaction that is not deleted. Amounts
  /// are always above zero, so only a month without them equals [empty].
  bool get hasTransactions => this != empty;

  @override
  bool operator ==(Object other) =>
      other is MonthSummary &&
      other.income == income &&
      other.expenses == expenses;

  @override
  int get hashCode => Object.hash(income, expenses);

  @override
  String toString() =>
      'MonthSummary(income ${income.pesos}, expenses ${expenses.pesos})';
}
