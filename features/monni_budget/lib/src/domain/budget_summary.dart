import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_status.dart';
import 'package:monni_budget/src/domain/budget_usage.dart';

/// The month's budget as a whole, for the green summary card: what the
/// categories with a limit spent against the sum of their limits, and the
/// alerts to show.
///
/// Categories without a limit are not part of it.
final class BudgetSummary {
  const BudgetSummary._({
    required this.spent,
    required this.limit,
    required this.alerts,
  });

  /// Adds up [usages] and picks the ones near or over their limit.
  factory BudgetSummary.of(Iterable<BudgetUsage> usages) {
    var spent = Money.zero;
    var limit = Money.zero;
    final alerts = <BudgetUsage>[];
    for (final usage in usages) {
      spent += usage.spent;
      limit += usage.limit;
      if (usage.status != BudgetStatus.normal) alerts.add(usage);
    }
    alerts.sort(_byUrgency);
    return BudgetSummary._(
      spent: spent,
      limit: limit,
      alerts: List.unmodifiable(alerts),
    );
  }

  /// No category has a limit: a new month or no budget yet.
  static const BudgetSummary empty = BudgetSummary._(
    spent: Money.zero,
    limit: Money.zero,
    alerts: [],
  );

  /// Spent by the categories with a limit.
  final Money spent;

  /// Sum of the limits.
  final Money limit;

  /// Categories near or over their limit: exceeded first, then by the
  /// share used, highest first.
  final List<BudgetUsage> alerts;

  /// Whether any category has a limit.
  bool get hasBudget => limit.isPositive;

  /// What is left to spend. Negative once the budget is exceeded.
  Money get available => limit - spent;

  /// Status of the whole budget, or null without one.
  BudgetStatus? get status => hasBudget ? BudgetStatus.of(spent, limit) : null;

  /// Whole percentage for the donut, not clamped (112 is 112); 0 without a
  /// budget. See [BudgetStatus.displayPercentOf].
  int get displayPercent =>
      hasBudget ? BudgetStatus.displayPercentOf(spent, limit) : 0;

  /// Exceeded before near the limit; then the larger share first, compared
  /// as `a.spent · b.limit` against `b.spent · a.limit`, never as doubles.
  static int _byUrgency(BudgetUsage a, BudgetUsage b) {
    final byStatus = _rank(b.status).compareTo(_rank(a.status));
    if (byStatus != 0) return byStatus;
    final aShare = BigInt.from(a.spent.pesos) * BigInt.from(b.limit.pesos);
    final bShare = BigInt.from(b.spent.pesos) * BigInt.from(a.limit.pesos);
    return bShare.compareTo(aShare);
  }

  static int _rank(BudgetStatus status) => switch (status) {
    BudgetStatus.normal => 0,
    BudgetStatus.nearLimit => 1,
    BudgetStatus.exceeded => 2,
  };

  @override
  bool operator ==(Object other) =>
      other is BudgetSummary &&
      other.spent == spent &&
      other.limit == limit &&
      _sameAlerts(other.alerts, alerts);

  static bool _sameAlerts(List<BudgetUsage> a, List<BudgetUsage> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(spent, limit, Object.hashAll(alerts));

  @override
  String toString() =>
      'BudgetSummary(spent ${spent.pesos}, limit ${limit.pesos}, '
      '${alerts.length} alerts)';
}
