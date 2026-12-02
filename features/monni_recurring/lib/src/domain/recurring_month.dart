import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_occurrence.dart';
import 'package:monni_recurring/src/domain/recurring_status.dart';

/// The fixed items of a month, as the list shows them.
abstract final class RecurringMonth {
  /// The items that apply to [month] with their due date and status, in
  /// list order (see [RecurringOccurrence.compare]).
  ///
  /// [paidItemIds] are the items with a payment that month; finding them
  /// (transactions with a `recurringItemId`) is the caller's job.
  static List<RecurringOccurrence> occurrences({
    required List<RecurringItem> items,
    required YearMonth month,
    required LocalDate today,
    required Set<String> paidItemIds,
  }) {
    final list = [
      for (final item in items)
        if (item.appliesTo(month))
          _occurrence(item, month, today, paidItemIds.contains(item.id)),
    ]..sort(RecurringOccurrence.compare);
    return List.unmodifiable(list);
  }

  static RecurringOccurrence _occurrence(
    RecurringItem item,
    YearMonth month,
    LocalDate today,
    bool isPaid,
  ) {
    final dueDate = item.dueDateIn(month);
    return RecurringOccurrence(
      item: item,
      month: month,
      dueDate: dueDate,
      status: RecurringStatus.of(
        dueDate: dueDate,
        today: today,
        isPaid: isPaid,
      ),
    );
  }
}
