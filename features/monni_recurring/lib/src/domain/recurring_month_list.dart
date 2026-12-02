import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_month.dart';
import 'package:monni_recurring/src/domain/recurring_occurrence.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';
import 'package:monni_recurring/src/domain/recurring_status.dart';

/// What the Gastos fijos screen shows as a whole.
enum RecurringMonthState {
  /// No fixed expense at all and no payment: «Sin gastos fijos».
  noItems,

  /// There are fixed expenses, but none applies to this month and nothing
  /// was paid (e.g. they all start next month). The screen shows the same
  /// empty state as [noItems].
  nothingDue,

  /// Nothing left to pay and at least one payment: «Todo pagado».
  allPaid,

  /// Something is still pending, due today or overdue.
  hasPending,
}

/// A card of «Pagados». It comes from the payment, so an item paused or
/// deleted after paying still shows.
final class RecurringPaidEntry {
  /// Creates the entry.
  const RecurringPaidEntry({
    required this.payment,
    required this.name,
    required this.item,
  });

  /// What was paid (the real amount, adjustments included) and when.
  final RecurringPayment payment;

  /// The item's current name while it lives; otherwise the name it had
  /// when paid.
  final String name;

  /// The item, active or paused; null once deleted.
  final RecurringItem? item;

  /// The category the payment counted under.
  String get categoryId => payment.categoryId;

  /// Order of «Pagados»: the most recent payment first, then by name
  /// (case and accents do not matter), then by payment id.
  static int compare(RecurringPaidEntry a, RecurringPaidEntry b) {
    final byDate = b.payment.date.compareTo(a.payment.date);
    if (byDate != 0) return byDate;
    final byName = RecurringRules.nameKey(a.name)
        .compareTo(RecurringRules.nameKey(b.name));
    if (byName != 0) return byName;
    return a.payment.id.compareTo(b.payment.id);
  }

  @override
  bool operator ==(Object other) =>
      other is RecurringPaidEntry &&
      other.payment == payment &&
      other.name == name &&
      other.item == item;

  @override
  int get hashCode => Object.hash(payment, name, item);

  @override
  String toString() => 'RecurringPaidEntry($name, ${payment.date})';
}

/// The fixed expenses of a month: what is left to pay and what was paid,
/// with their counts and totals.
final class RecurringMonthList {
  RecurringMonthList._({
    required this.month,
    required this.hasItems,
    required List<RecurringOccurrence> pending,
    required List<RecurringPaidEntry> paid,
  }) : pending = List.unmodifiable(pending),
       paid = List.unmodifiable(paid);

  /// Builds the list of [month] seen on [today] from the live [items]
  /// (active and paused) and the month's [payments] by item id.
  ///
  /// Pending: the items that apply to [month] and have no payment, overdue
  /// first ([RecurringOccurrence.compare]). Paid: one entry per payment,
  /// whether its item is active, paused or deleted
  /// ([RecurringPaidEntry.compare]).
  factory RecurringMonthList.build({
    required List<RecurringItem> items,
    required Map<String, RecurringPayment> payments,
    required YearMonth month,
    required LocalDate today,
  }) {
    final byId = {for (final item in items) item.id: item};
    final pending = [
      for (final occurrence in RecurringMonth.occurrences(
        items: items,
        month: month,
        today: today,
        paidItemIds: payments.keys.toSet(),
      ))
        if (occurrence.status != RecurringStatus.paid) occurrence,
    ];
    final paid = [
      for (final MapEntry(key: itemId, value: payment) in payments.entries)
        _paidEntry(payment, byId[itemId]),
    ]..sort(RecurringPaidEntry.compare);
    return RecurringMonthList._(
      month: month,
      hasItems: items.isNotEmpty,
      pending: pending,
      paid: paid,
    );
  }

  static RecurringPaidEntry _paidEntry(
    RecurringPayment payment,
    RecurringItem? item,
  ) => RecurringPaidEntry(
    payment: payment,
    name: item?.name ?? payment.note ?? '',
    item: item,
  );

  /// The month shown.
  final YearMonth month;

  /// Whether there is any live fixed expense, applying to this month or
  /// not.
  final bool hasItems;

  /// Left to pay: pending, due today or overdue, in list order.
  final List<RecurringOccurrence> pending;

  /// Paid this month, the most recent first.
  final List<RecurringPaidEntry> paid;

  /// The «Pendientes» counter.
  int get pendingCount => pending.length;

  /// The «Pagados» counter.
  int get paidCount => paid.length;

  /// «Próximos pagos»: the usual amounts still to pay, overdue included.
  Money get upcomingTotal => pending.fold(
    Money.zero,
    (total, occurrence) => total + occurrence.item.amount,
  );

  /// «Pagado este mes»: what was really paid, adjustments included.
  Money get paidTotal =>
      paid.fold(Money.zero, (total, entry) => total + entry.payment.amount);

  /// What the screen shows as a whole.
  RecurringMonthState get state {
    if (pending.isNotEmpty) return RecurringMonthState.hasPending;
    if (paid.isNotEmpty) return RecurringMonthState.allPaid;
    return hasItems
        ? RecurringMonthState.nothingDue
        : RecurringMonthState.noItems;
  }

  @override
  bool operator ==(Object other) =>
      other is RecurringMonthList &&
      other.month == month &&
      other.hasItems == hasItems &&
      _listEquals(other.pending, pending) &&
      _listEquals(other.paid, paid);

  @override
  int get hashCode => Object.hash(
    month,
    hasItems,
    Object.hashAll(pending),
    Object.hashAll(paid),
  );

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
