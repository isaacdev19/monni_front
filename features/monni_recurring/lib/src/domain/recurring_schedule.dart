import 'package:core/core.dart';

/// When a fixed item falls due in a given month.
abstract final class RecurringSchedule {
  /// First day of the month an item can be due on.
  static const int firstDay = 1;

  /// Last day of the month an item can be due on.
  static const int lastDay = 31;

  /// The real day [dayOfMonth] falls on in [month]: the same day, or the
  /// month's last day when the month is shorter (31 → April 30, 29 →
  /// February 28 in 2027 and February 29 in 2028).
  ///
  /// Throws [ArgumentError] unless [dayOfMonth] is 1 to 31; the database
  /// and `RecurringRules` already keep it there.
  static LocalDate dueDate(int dayOfMonth, YearMonth month) {
    if (dayOfMonth < firstDay || dayOfMonth > lastDay) {
      throw ArgumentError.value(dayOfMonth, 'dayOfMonth', 'Must be 1 to 31.');
    }
    final last = month.lastDay.day;
    return LocalDate(
      month.year,
      month.month,
      dayOfMonth < last ? dayOfMonth : last,
    );
  }
}
