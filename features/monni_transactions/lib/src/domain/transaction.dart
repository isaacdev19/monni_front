import 'package:core/core.dart';

/// An expense or income the user registered.
final class Transaction {
  /// Creates a transaction.
  const Transaction({
    required this.id,
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.note,
    required this.isFixed,
    required this.recurringItemId,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  /// UUID of the transaction.
  final String id;

  /// Expense or income: it gives the sign of [amount].
  final EntryKind kind;

  /// Always greater than zero.
  final Money amount;

  /// Category of the same kind.
  final String categoryId;

  /// Calendar day of the transaction, in the user's local time.
  final LocalDate date;

  /// Optional note, already trimmed. Never empty.
  final String? note;

  /// Whether it is a fixed expense or income.
  final bool isFixed;

  /// Recurring item this transaction pays, if any.
  final String? recurringItemId;

  /// When it was created, in UTC.
  final DateTime createdAt;

  /// When it last changed, in UTC.
  final DateTime updatedAt;

  /// When it was soft deleted, in UTC. Null while it is alive.
  final DateTime? deletedAt;

  /// Whether it was soft deleted.
  bool get isDeleted => deletedAt != null;

  @override
  bool operator ==(Object other) =>
      other is Transaction &&
      other.id == id &&
      other.kind == kind &&
      other.amount == amount &&
      other.categoryId == categoryId &&
      other.date == date &&
      other.note == note &&
      other.isFixed == isFixed &&
      other.recurringItemId == recurringItemId &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    amount,
    categoryId,
    date,
    note,
    isFixed,
    recurringItemId,
    createdAt,
    updatedAt,
    deletedAt,
  );

  @override
  String toString() =>
      'Transaction($date, ${kind.name}, ${amount.pesos}, $categoryId'
      '${isDeleted ? ', deleted' : ''})';
}
