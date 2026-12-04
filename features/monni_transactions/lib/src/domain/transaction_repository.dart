import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/day_group.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';
import 'package:monni_transactions/src/domain/transaction_filter.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';

/// Reads and writes transactions. Screens use it, never the database.
///
/// Writes throw a [TransactionFailure] when a rule rejects them.
abstract interface class TransactionRepository {
  /// Transactions of [month] that are not deleted and pass [filter]: newest
  /// day first, and within a day the most recently created first.
  Stream<List<Transaction>> watchMonth(
    YearMonth month, {
    TransactionFilter filter = TransactionFilter.all,
  });

  /// The same transactions as [watchMonth], grouped by day with each day's
  /// net total (see [DayGroup.groupByDay]). With a kind [filter], the day
  /// total nets only the transactions it shows. A day whose incomes and
  /// expenses cancel out keeps its group, with a net of zero.
  ///
  /// An empty list with a kind [filter] does not mean the month is empty:
  /// [watchMonthSummary] tells the two cases apart, since every amount is
  /// positive and the summary is never filtered.
  Stream<List<DayGroup>> watchMonthByDay(
    YearMonth month, {
    TransactionFilter filter = TransactionFilter.all,
  });

  /// The [limit] most recent transactions of any month that are not
  /// deleted: newest day first, then the most recently created. [limit] is
  /// greater than 0.
  Stream<List<Transaction>> watchLatest({required int limit});

  /// Income, expenses and available of the whole [month], without deleted
  /// ones. Never filtered by kind.
  Stream<MonthSummary> watchMonthSummary(YearMonth month);

  /// The transaction [id], even if deleted. Null when it never existed.
  Future<Transaction?> findById(String id);

  /// Registers a transaction.
  ///
  /// Throws [TransactionAmountInvalid], [TransactionNoteTooLong],
  /// [TransactionCategoryNotFound], [TransactionCategoryKindMismatch],
  /// [TransactionCategoryArchived], [TransactionRecurringItemNotFound] or
  /// [TransactionRecurringAlreadyPaid].
  Future<Transaction> create(TransactionInput input);

  /// Replaces the fields of the transaction [id] with [input].
  ///
  /// Same failures as [create], plus [TransactionNotFound],
  /// [TransactionKindChanged] (the kind never changes) and
  /// [TransactionPaymentMonthChanged] (a recurring payment only moves
  /// within its month). An archived category or a deleted recurring item
  /// is kept if it does not change.
  Future<Transaction> update(String id, TransactionInput input);

  /// The live payment of the recurring item [recurringItemId] in [month]
  /// (a transaction with its id dated in that month), or null.
  Future<Transaction?> findRecurringPayment(
    String recurringItemId,
    YearMonth month,
  );

  /// The live payments of [month], by recurring item id. If an item ever
  /// had two, the most recent one (latest date, then latest created).
  Stream<Map<String, Transaction>> watchRecurringPayments(YearMonth month);

  /// Registers the payment [input] of a recurring item in the month of
  /// `input.date`, or returns the live one it already has there: paying
  /// twice never makes two. Unlike [create], an archived category is
  /// accepted, since the item may keep one.
  ///
  /// [input] must be a fixed expense with a `recurringItemId`; anything
  /// else is a programming error ([ArgumentError]). Throws
  /// [TransactionAmountInvalid], [TransactionNoteTooLong],
  /// [TransactionCategoryNotFound], [TransactionCategoryKindMismatch] or
  /// [TransactionRecurringItemNotFound].
  Future<Transaction> payRecurring(TransactionInput input);

  /// Soft deletes the live payment of [recurringItemId] in [month]. Does
  /// nothing when there is none.
  Future<void> undoRecurringPayment(String recurringItemId, YearMonth month);

  /// Soft deletes the transaction [id]. Throws [TransactionNotFound].
  Future<void> delete(String id);

  /// Brings back the deleted transaction [id] (undo). Throws
  /// [TransactionNotFound], [TransactionCategoryNotFound] if its category
  /// was deleted meanwhile, or [TransactionRecurringAlreadyPaid] if it is
  /// a recurring payment and its month was paid again meanwhile.
  Future<void> restore(String id);
}
