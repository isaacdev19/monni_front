import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/change_direction.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';

/// How the month available moved compared with the previous month.
///
/// Built with [AvailableChange.between]. Every value is whole pesos; the
/// percentage of a [PercentChange] is worked out only when it is shown.
sealed class AvailableChange {
  const AvailableChange();

  /// The change from [previous] to [current]:
  ///
  /// - [NoPreviousMonth] when [previous] has no transactions (none at all,
  ///   or only deleted ones), so nothing shows a made-up 0%.
  /// - [ChangeFromZero] when [previous] had transactions and closed at
  ///   exactly $ 0: no percentage exists, the difference in pesos does.
  /// - [PercentChange] otherwise, over the absolute value of the previous
  ///   available, so a negative base never flips the sign.
  factory AvailableChange.between(MonthSummary previous, MonthSummary current) {
    if (!previous.hasTransactions) return const NoPreviousMonth();
    final difference = current.available - previous.available;
    final before = previous.available;
    if (before.isZero) return ChangeFromZero(difference);
    return PercentChange(
      difference: difference,
      base: before.isNegative ? -before : before,
    );
  }
}

/// The previous month has no transactions to compare with.
final class NoPreviousMonth extends AvailableChange {
  /// Creates the value.
  const NoPreviousMonth();

  @override
  bool operator ==(Object other) => other is NoPreviousMonth;

  @override
  int get hashCode => (NoPreviousMonth).hashCode;

  @override
  String toString() => 'NoPreviousMonth()';
}

/// The previous month closed at exactly $ 0, so only the [difference] in
/// pesos can be shown, e.g. "↑ $ 150.000".
final class ChangeFromZero extends AvailableChange {
  /// Creates the change of [difference] pesos.
  const ChangeFromZero(this.difference);

  /// Current available minus the previous one (which was zero).
  final Money difference;

  /// Which way it moved.
  ChangeDirection get direction => ChangeDirection.of(difference.pesos);

  @override
  bool operator ==(Object other) =>
      other is ChangeFromZero && other.difference == difference;

  @override
  int get hashCode => difference.hashCode;

  @override
  String toString() => 'ChangeFromZero(${difference.pesos})';
}

/// A change of [difference] pesos over a [base] of the previous available
/// in absolute value, e.g. "↑ 8,4%".
final class PercentChange extends AvailableChange {
  /// Creates the change. [base] is greater than zero.
  PercentChange({required this.difference, required this.base})
    : assert(base.isPositive, 'The base is |previous available| > 0.');

  /// Current available minus the previous one.
  final Money difference;

  /// The previous available in absolute value.
  final Money base;

  /// Which way it moved, from [difference] in pesos.
  ChangeDirection get direction => ChangeDirection.of(difference.pesos);

  /// Size of the change in tenths of a point, rounded half up: 84 is 8,4%.
  ///
  /// Always the magnitude; [direction] gives the sign. Worked out with
  /// [BigInt] because `|difference| · 2000` passes 2^53, where web ints
  /// stop being exact.
  int get tenthsOfPercent {
    final diff = BigInt.from(difference.pesos).abs();
    final over = BigInt.from(base.pesos);
    final twice = BigInt.two * over;
    return ((diff * BigInt.from(2000) + over) ~/ twice).toInt();
  }

  @override
  bool operator ==(Object other) =>
      other is PercentChange &&
      other.difference == difference &&
      other.base == base;

  @override
  int get hashCode => Object.hash(difference, base);

  @override
  String toString() =>
      'PercentChange(difference ${difference.pesos}, base ${base.pesos})';
}
