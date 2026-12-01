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
  /// [TransactionCategoryArchived] or [TransactionRecurringItemNotFound].
  Future<Transaction> create(TransactionInput input);

  /// Replaces the fields of the transaction [id] with [input].
  ///
  /// Same failures as [create], plus [TransactionNotFound]. An archived
  /// category is kept if it does not change.
  Future<Transaction> update(String id, TransactionInput input);

  /// Soft deletes the transaction [id]. Throws [TransactionNotFound].
  Future<void> delete(String id);

  /// Brings back the deleted transaction [id] (undo). Throws
  /// [TransactionNotFound], or [TransactionCategoryNotFound] if its
  /// category was deleted meanwhile.
  Future<void> restore(String id);
}
