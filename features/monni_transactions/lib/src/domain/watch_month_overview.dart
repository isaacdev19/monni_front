import 'dart:async';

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
  Stream<MonthOverview> call(YearMonth month) => _combineLatest(
    _transactions.watchMonthSummary(month),
    _transactions.watchMonthSummary(month.previous),
    (current, previous) =>
        MonthOverview(month: month, current: current, previous: previous),
  ).distinct();
}

/// The latest value of [a] and of [b] through [combine], every time either
/// emits once both have. Errors pass through; it closes when both close.
Stream<T> _combineLatest<T>(
  Stream<MonthSummary> a,
  Stream<MonthSummary> b,
  T Function(MonthSummary a, MonthSummary b) combine,
) {
  late final StreamController<T> controller;
  StreamSubscription<MonthSummary>? subA;
  StreamSubscription<MonthSummary>? subB;
  MonthSummary? lastA;
  MonthSummary? lastB;
  var open = 2;

  void emit() {
    final valueA = lastA;
    final valueB = lastB;
    if (valueA != null && valueB != null) {
      controller.add(combine(valueA, valueB));
    }
  }

  void done() {
    if (--open == 0) unawaited(controller.close());
  }

  controller = StreamController<T>(
    onListen: () {
      subA = a.listen(
        (value) {
          lastA = value;
          emit();
        },
        onError: controller.addError,
        onDone: done,
      );
      subB = b.listen(
        (value) {
          lastB = value;
          emit();
        },
        onError: controller.addError,
        onDone: done,
      );
    },
    onPause: () {
      subA?.pause();
      subB?.pause();
    },
    onResume: () {
      subA?.resume();
      subB?.resume();
    },
    onCancel: () async {
      await Future.wait([?subA?.cancel(), ?subB?.cancel()]);
    },
  );
  return controller.stream;
}
