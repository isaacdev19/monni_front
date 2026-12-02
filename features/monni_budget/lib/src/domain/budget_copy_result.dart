import 'package:core/core.dart';

/// What happened when a month's budget was prepared from an earlier one.
sealed class BudgetCopyResult {
  const BudgetCopyResult();
}

/// The limits of [from] were copied: «Copiamos tu presupuesto de
/// noviembre».
final class BudgetCopied extends BudgetCopyResult {
  /// Creates the result.
  const BudgetCopied({required this.from, required this.count});

  /// The month the limits came from.
  final YearMonth from;

  /// How many limits were copied.
  final int count;

  @override
  bool operator ==(Object other) =>
      other is BudgetCopied && other.from == from && other.count == count;

  @override
  int get hashCode => Object.hash(from, count);

  @override
  String toString() => 'BudgetCopied(from $from, $count)';
}

/// Nothing to do: the month already has a budget, was emptied on purpose,
/// or is a past month that is never filled afterwards.
final class BudgetAlreadySet extends BudgetCopyResult {
  /// Creates the result.
  const BudgetAlreadySet();

  @override
  bool operator ==(Object other) => other is BudgetAlreadySet;

  @override
  int get hashCode => (BudgetAlreadySet).hashCode;

  @override
  String toString() => 'BudgetAlreadySet()';
}

/// No earlier month has limits: the screen offers «Crear presupuesto».
final class NoBudgetToCopy extends BudgetCopyResult {
  /// Creates the result.
  const NoBudgetToCopy();

  @override
  bool operator ==(Object other) => other is NoBudgetToCopy;

  @override
  int get hashCode => (NoBudgetToCopy).hashCode;

  @override
  String toString() => 'NoBudgetToCopy()';
}
