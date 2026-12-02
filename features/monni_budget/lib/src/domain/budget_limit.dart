import 'package:core/core.dart';

/// The limit of one expense category in one month.
final class BudgetLimit {
  /// Creates the limit.
  const BudgetLimit({
    required this.id,
    required this.month,
    required this.categoryId,
    required this.limit,
    required this.createdAt,
    required this.updatedAt,
  });

  /// UUID of the row.
  final String id;

  /// Month it applies to.
  final YearMonth month;

  /// Expense category it limits.
  final String categoryId;

  /// Limit in whole pesos. Always greater than zero.
  final Money limit;

  /// When it was created, in UTC.
  final DateTime createdAt;

  /// When it last changed, in UTC.
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is BudgetLimit &&
      other.id == id &&
      other.month == month &&
      other.categoryId == categoryId &&
      other.limit == limit &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, month, categoryId, limit, createdAt, updatedAt);

  @override
  String toString() => 'BudgetLimit($month, $categoryId, ${limit.pesos})';
}
