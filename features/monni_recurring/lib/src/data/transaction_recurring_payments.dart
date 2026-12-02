import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_payments.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// [RecurringPayments] on the transactions feature's public
/// [TransactionRepository]: a payment is a fixed expense with the item's
/// id, its category and its name as the note.
final class TransactionRecurringPayments implements RecurringPayments {
  /// Creates the payments on `transactions`.
  const TransactionRecurringPayments(this._transactions);

  final TransactionRepository _transactions;

  @override
  Stream<Map<String, RecurringPayment>> watchMonth(YearMonth month) =>
      _transactions
          .watchRecurringPayments(month)
          .map(
            (payments) => {
              for (final MapEntry(key: itemId, value: transaction)
                  in payments.entries)
                itemId: _toPayment(transaction),
            },
          );

  @override
  Future<RecurringPayment> pay({
    required RecurringItem item,
    required Money amount,
    required LocalDate date,
  }) async {
    final input = TransactionInput(
      kind: EntryKind.expense,
      amount: amount,
      categoryId: item.categoryId,
      date: date,
      note: item.name,
      isFixed: true,
      recurringItemId: item.id,
    );
    try {
      return _toPayment(await _transactions.payRecurring(input));
    } on TransactionRecurringItemNotFound {
      throw RecurringItemNotFound(item.id);
    } on TransactionRecurringAlreadyPaid {
      // Another device paid it at the same moment: that payment wins.
      final paid = await _transactions.findRecurringPayment(
        item.id,
        date.yearMonth,
      );
      if (paid == null) rethrow;
      return _toPayment(paid);
    }
  }

  @override
  Future<void> undo(String itemId, YearMonth month) =>
      _transactions.undoRecurringPayment(itemId, month);

  static RecurringPayment _toPayment(Transaction transaction) =>
      RecurringPayment(
        id: transaction.id,
        recurringItemId: transaction.recurringItemId!,
        amount: transaction.amount,
        date: transaction.date,
        categoryId: transaction.categoryId,
        note: transaction.note,
      );
}
