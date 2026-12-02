import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_schedule.dart';

/// A fixed expense or income that repeats every month: the template, one
/// row of `recurring_items`.
///
/// It does not validate itself: saved rows already passed the database
/// checks, and user input goes through `RecurringRules` first.
final class RecurringItem {
  /// Creates the item.
  const RecurringItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.dayOfMonth,
    required this.startMonth,
    this.endMonth,
    this.isActive = true,
  });

  /// Unique id (UUID).
  final String id;

  /// Name shown to the user, e.g. «Arriendo».
  final String name;

  /// Expense or income. The MVP only shows expenses.
  final EntryKind kind;

  /// Usual amount. Greater than zero.
  final Money amount;

  /// Category of the item.
  final String categoryId;

  /// Day of the month it is due, 1 to 31. See [dueDateIn] for short
  /// months.
  final int dayOfMonth;

  /// First month it applies to.
  final YearMonth startMonth;

  /// Last month it applies to; null when it has no end.
  final YearMonth? endMonth;

  /// Whether it still repeats. A paused item applies to no month.
  final bool isActive;

  /// Whether the item shows in [month]: it is active and [month] is
  /// between [startMonth] and [endMonth], both included. An item whose end
  /// comes before its start (never saved that way) applies to no month.
  bool appliesTo(YearMonth month) {
    if (!isActive || month.compareTo(startMonth) < 0) return false;
    final end = endMonth;
    return end == null || month.compareTo(end) <= 0;
  }

  /// The day it is due in [month], moved to the last day in shorter months.
  LocalDate dueDateIn(YearMonth month) =>
      RecurringSchedule.dueDate(dayOfMonth, month);

  @override
  bool operator ==(Object other) =>
      other is RecurringItem &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.amount == amount &&
      other.categoryId == categoryId &&
      other.dayOfMonth == dayOfMonth &&
      other.startMonth == startMonth &&
      other.endMonth == endMonth &&
      other.isActive == isActive;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    amount,
    categoryId,
    dayOfMonth,
    startMonth,
    endMonth,
    isActive,
  );

  @override
  String toString() => 'RecurringItem($id, $name, day $dayOfMonth)';
}
