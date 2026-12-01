import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/available_change.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';

/// What the «Disponible del mes» card shows: the [month]'s summary (the
/// available and the income and expense tiles) and how the available moved
/// compared with the previous calendar month.
final class MonthOverview {
  /// Creates the overview; [change] is worked out from the two summaries.
  MonthOverview({
    required this.month,
    required this.current,
    required this.previous,
  }) : change = AvailableChange.between(previous, current);

  /// The month shown.
  final YearMonth month;

  /// Income, expenses and available of [month].
  final MonthSummary current;

  /// The same for the month before [month].
  final MonthSummary previous;

  /// How the available moved from [previous] to [current].
  final AvailableChange change;

  @override
  bool operator ==(Object other) =>
      other is MonthOverview &&
      other.month == month &&
      other.current == current &&
      other.previous == previous;

  @override
  int get hashCode => Object.hash(month, current, previous);

  @override
  String toString() => 'MonthOverview($month, $current, previous $previous)';
}
