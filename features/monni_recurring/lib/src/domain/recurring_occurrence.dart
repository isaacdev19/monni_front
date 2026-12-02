import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';
import 'package:monni_recurring/src/domain/recurring_status.dart';

/// A fixed item in one month: its real due date and where it stands.
final class RecurringOccurrence {
  /// Creates the occurrence.
  const RecurringOccurrence({
    required this.item,
    required this.month,
    required this.dueDate,
    required this.status,
  });

  /// The template.
  final RecurringItem item;

  /// The month it belongs to.
  final YearMonth month;

  /// The real day it is due, e.g. November 30 for day 31.
  final LocalDate dueDate;

  /// Pending, due today, overdue or paid.
  final RecurringStatus status;

  /// Order of the list: overdue first, then by due date, then by name
  /// (case and accents do not matter), then by id so the order never
  /// changes between runs.
  static int compare(RecurringOccurrence a, RecurringOccurrence b) {
    final aOverdue = a.status == RecurringStatus.overdue;
    final bOverdue = b.status == RecurringStatus.overdue;
    if (aOverdue != bOverdue) return aOverdue ? -1 : 1;
    final byDate = a.dueDate.compareTo(b.dueDate);
    if (byDate != 0) return byDate;
    final byName = RecurringRules.nameKey(a.item.name)
        .compareTo(RecurringRules.nameKey(b.item.name));
    if (byName != 0) return byName;
    return a.item.id.compareTo(b.item.id);
  }

  @override
  bool operator ==(Object other) =>
      other is RecurringOccurrence &&
      other.item == item &&
      other.month == month &&
      other.dueDate == dueDate &&
      other.status == status;

  @override
  int get hashCode => Object.hash(item, month, dueDate, status);

  @override
  String toString() =>
      'RecurringOccurrence(${item.name}, $dueDate, ${status.name})';
}
