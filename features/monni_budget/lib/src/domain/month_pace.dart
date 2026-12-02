import 'package:core/core.dart';

enum _When { past, current, future }

/// How far into [month] we are: the current day over the days in the
/// month (business rule «Month pace»).
///
/// Built with [MonthPace.of], which gets today as data: the caller passes
/// the day from its clock, so this never reads the time.
final class MonthPace {
  const MonthPace._({
    required this.month,
    required this.elapsedDays,
    required this.daysInMonth,
    required this._when,
  });

  /// The pace of [month] seen on [today]. A past month counts as fully
  /// elapsed and a future one as not started.
  factory MonthPace.of(YearMonth month, LocalDate today) {
    final days = month.lastDay.day;
    final order = month.compareTo(today.yearMonth);
    final when = order < 0
        ? _When.past
        : order > 0
        ? _When.future
        : _When.current;
    return MonthPace._(
      month: month,
      elapsedDays: switch (when) {
        _When.past => days,
        _When.current => today.day,
        _When.future => 0,
      },
      daysInMonth: days,
      when: when,
    );
  }

  /// The month measured.
  final YearMonth month;

  /// Days gone, today included: 15 on the 15th, every day for a past
  /// month, 0 for a future one.
  final int elapsedDays;

  /// Days in [month]: 28 to 31 (29 for February in a leap year).
  final int daysInMonth;

  final _When _when;

  /// Whether [month] already ended.
  bool get isPast => _when == _When.past;

  /// Whether today is in [month], its last day included.
  bool get isCurrent => _when == _When.current;

  /// Whether [month] has not started.
  bool get isFuture => _when == _When.future;

  /// Pace in tenths of a point, rounded half up: 483 is 48,3 %.
  int get tenthsOfPercent =>
      (elapsedDays * 2000 + daysInMonth) ~/ (2 * daysInMonth);

  @override
  bool operator ==(Object other) =>
      other is MonthPace &&
      other.month == month &&
      other.elapsedDays == elapsedDays &&
      other.daysInMonth == daysInMonth &&
      other._when == _when;

  @override
  int get hashCode => Object.hash(month, elapsedDays, daysInMonth, _when);

  @override
  String toString() =>
      'MonthPace($month, $elapsedDays/$daysInMonth, ${_when.name})';
}
