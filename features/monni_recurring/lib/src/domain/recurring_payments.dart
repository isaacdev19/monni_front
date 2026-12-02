import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';

/// A payment of a fixed item: the transaction that marks it paid in a
/// month.
final class RecurringPayment {
  /// Creates the payment.
  const RecurringPayment({
    required this.id,
    required this.recurringItemId,
    required this.amount,
    required this.date,
    required this.categoryId,
    this.note,
  });

  /// Id of the transaction.
  final String id;

  /// The item it pays.
  final String recurringItemId;

  /// What was paid; the usual amount or the one adjusted for that month.
  final Money amount;

  /// The day it was recorded on, in the month it pays.
  final LocalDate date;

  /// The category it counted under in Movimientos and Presupuesto.
  final String categoryId;

  /// The item's name when it was paid; shown once the item is deleted.
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is RecurringPayment &&
      other.id == id &&
      other.recurringItemId == recurringItemId &&
      other.amount == amount &&
      other.date == date &&
      other.categoryId == categoryId &&
      other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, recurringItemId, amount, date, categoryId, note);

  @override
  String toString() =>
      'RecurringPayment($id, $recurringItemId, ${amount.pesos}, $date)';
}

/// Where payments of fixed items are kept. `data/` implements it on the
/// transactions feature; the domain only sees this.
abstract interface class RecurringPayments {
  /// The live payments of [month], by item id.
  Stream<Map<String, RecurringPayment>> watchMonth(YearMonth month);

  /// Records [amount] for [item] on [date], or returns the payment it
  /// already has in that month. Throws [RecurringItemNotFound] when the
  /// item was deleted.
  Future<RecurringPayment> pay({
    required RecurringItem item,
    required Money amount,
    required LocalDate date,
  });

  /// Soft deletes the payment of [itemId] in [month]; nothing if none.
  Future<void> undo(String itemId, YearMonth month);
}
