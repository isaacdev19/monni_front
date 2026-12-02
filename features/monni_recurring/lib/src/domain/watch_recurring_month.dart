import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_month_list.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';
import 'package:monni_recurring/src/domain/recurring_repository.dart';

/// Watches the Gastos fijos list of a month: pending and paid, with their
/// counts and totals ([RecurringMonthList]).
///
/// Two queries in all, whatever the number of items: the live items and
/// the month's payments. Paying, undoing, editing, pausing or deleting
/// emits a new list.
final class WatchRecurringMonth {
  /// Creates the use case on `items` and `payments`.
  const WatchRecurringMonth({required this._items, required this._payments});

  final RecurringRepository _items;
  final RecurringPayments _payments;

  /// The list of [month] seen on [today]. The screen passes the current
  /// month and reads [today] from the clock `app` injects.
  Stream<RecurringMonthList> call(YearMonth month, LocalDate today) =>
      combineLatest2<
        List<RecurringItem>,
        Map<String, RecurringPayment>,
        RecurringMonthList
      >(
        _items.watchAll(),
        _payments.watchMonth(month),
        (items, payments) => RecurringMonthList.build(
          items: items,
          payments: payments,
          month: month,
          today: today,
        ),
      );
}
