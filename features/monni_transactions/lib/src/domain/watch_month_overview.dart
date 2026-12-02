import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/month_overview.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';

/// Watches a month's overview: its summary and the change of the available
/// against the previous calendar month (2027-01 against 2026-12).
///
/// It only reads [TransactionRepository.watchMonthSummary], which already
/// leaves deleted transactions out.
final class WatchMonthOverview {
  /// Creates the use case over [_transactions].
  const WatchMonthOverview(this._transactions);

  final TransactionRepository _transactions;

  /// Emits once both months are known, then again whenever either changes.
  ///
  /// Any write makes both month queries run again, so the same overview
  /// would come twice; [Stream.distinct] drops the repeat.
  Stream<MonthOverview> call(YearMonth month) => combineLatest2(
    _transactions.watchMonthSummary(month),
    _transactions.watchMonthSummary(month.previous),
    (MonthSummary current, MonthSummary previous) =>
        MonthOverview(month: month, current: current, previous: previous),
  ).distinct();
}
