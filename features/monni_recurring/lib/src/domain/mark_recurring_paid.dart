import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_payment_date.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';

/// «Marcar pagado»: records the payment of a fixed item in a month.
///
/// The amount can change for that month only: the item's usual amount
/// never does. Paying twice returns the first payment.
final class MarkRecurringPaid {
  /// Creates the use case on `payments`.
  const MarkRecurringPaid(this._payments);

  final RecurringPayments _payments;

  /// Pays [item] in [month], seen on [today]. [paidAmount] is what was paid
  /// this month; null pays the usual amount.
  ///
  /// The payment is dated [today] in the current month and on the last day
  /// of a past month ([RecurringPaymentDate]). Throws
  /// [RecurringPaymentAmountInvalid], [RecurringNotDueInMonth] (paused, out
  /// of range or a future month) or [RecurringItemNotFound].
  Future<RecurringPayment> call({
    required RecurringItem item,
    required YearMonth month,
    required LocalDate today,
    Money? paidAmount,
  }) async {
    final amount = paidAmount ?? item.amount;
    if (!amount.isPositive || amount.pesos > Money.maxPesos) {
      throw RecurringPaymentAmountInvalid(amount);
    }
    final date = RecurringPaymentDate.of(month, today);
    if (date == null || !item.appliesTo(month)) {
      throw RecurringNotDueInMonth(item.id, month);
    }
    return _payments.pay(item: item, amount: amount, date: date);
  }
}
