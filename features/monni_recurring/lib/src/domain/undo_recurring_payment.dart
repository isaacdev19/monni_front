import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';

/// «Deshacer»: takes back the payment of a fixed item in a month, without
/// asking. Paying again later records a new payment and asks the amount
/// again: nothing remembers the old one.
final class UndoRecurringPayment {
  /// Creates the use case on `payments`.
  const UndoRecurringPayment(this._payments);

  final RecurringPayments _payments;

  /// Soft deletes the payment of [item] in [month]. Does nothing, and does
  /// not fail, when there is none.
  Future<void> call({required RecurringItem item, required YearMonth month}) =>
      _payments.undo(item.id, month);
}
