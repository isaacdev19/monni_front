import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';

/// «Deshacer»: takes back the payment of a fixed item in a month, without
/// asking. Paying again later records a new payment and asks the amount
/// again: nothing remembers the old one.
final class UndoRecurringPayment {
  /// Creates the use case on `payments`.
  const UndoRecurringPayment(this._payments);

  final RecurringPayments _payments;

  /// Soft deletes the payment of the item [itemId] in [month]. Does
  /// nothing, and does not fail, when there is none. It takes the id, not
  /// the item, so a payment whose item was deleted can be undone too.
  Future<void> call({required String itemId, required YearMonth month}) =>
      _payments.undo(itemId, month);
}
