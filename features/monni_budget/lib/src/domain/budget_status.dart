import 'package:core/core.dart';

/// How much of its limit a budget used. A category without a limit has no
/// status: it is not part of the budget.
enum BudgetStatus {
  /// Below 85 % of the limit.
  normal,

  /// From 85 % up to the limit, 100 % included.
  nearLimit,

  /// Above the limit.
  exceeded;

  /// The status of [spent] against a [limit] greater than zero.
  ///
  /// Compares whole pesos, never doubles: `spent > limit` is exceeded and
  /// `spent · 100 ≥ limit · 85` is near the limit. [BigInt] keeps
  /// `spent · 100` exact on the web, where ints stop at 2^53.
  static BudgetStatus of(Money spent, Money limit) {
    assert(limit.isPositive, 'A limit is greater than zero.');
    if (spent > limit) return exceeded;
    final scaledSpent = BigInt.from(spent.pesos) * BigInt.from(100);
    final threshold = BigInt.from(limit.pesos) * BigInt.from(85);
    return scaledSpent >= threshold ? nearLimit : normal;
  }

  /// Whole percentage of [limit] that [spent] is, in agreement with
  /// [status]: truncated while normal or near the limit (84.9 % is 84,
  /// 100 % is 100) and rounded up when exceeded (100.1 % is 101), so the
  /// number never contradicts the color. Not clamped: 250 % is 250.
  static int displayPercentOf(Money spent, Money limit) {
    assert(limit.isPositive, 'A limit is greater than zero.');
    final scaled = BigInt.from(spent.pesos) * BigInt.from(100);
    final over = BigInt.from(limit.pesos);
    final percent = of(spent, limit) == exceeded
        ? (scaled + over - BigInt.one) ~/ over
        : scaled ~/ over;
    return percent.toInt();
  }
}
