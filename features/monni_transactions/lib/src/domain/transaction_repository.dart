import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';

/// Reads and writes transactions. Screens use it, never the database.
///
/// Writes throw a [TransactionFailure] when a rule rejects them.
abstract interface class TransactionRepository {
  /// Transactions of [month] that are not deleted: newest day first, and
  /// within a day the most recently created first.
  Stream<List<Transaction>> watchMonth(YearMonth month);

  /// Income, expenses and available of [month], without deleted ones.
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
