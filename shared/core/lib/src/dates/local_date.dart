import 'package:core/src/dates/year_month.dart';

/// A calendar day, with no time and no time zone: `2026-11-30`.
///
/// It is the day the user sees on their device. It never goes through UTC,
/// so a purchase at 9 p.m. in Bogotá stays on its day. Stored as text
/// `YYYY-MM-DD`, which sorts like the calendar.
final class LocalDate implements Comparable<LocalDate> {
  /// Creates the day. Throws [ArgumentError] if it does not exist
  /// (for example February 30).
  LocalDate(this.year, this.month, this.day) {
    if (!_exists(year, month, day)) {
      throw ArgumentError('Not a real day: $year-$month-$day.');
    }
  }

  const LocalDate._(this.year, this.month, this.day);

  /// The calendar day of [dateTime], read as is: local stays local, UTC
  /// stays UTC. Pass a local time to get the user's day.
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate._(dateTime.year, dateTime.month, dateTime.day);

  /// Today on the device's calendar.
  factory LocalDate.today() => LocalDate.fromDateTime(DateTime.now());

  /// Parses `YYYY-MM-DD`. Throws [FormatException] for any other shape or a
  /// day that does not exist.
  factory LocalDate.parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) {
      throw FormatException('Expected YYYY-MM-DD.', text);
    }
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    if (!_exists(year, month, day)) {
      throw FormatException('Not a real day.', text);
    }
    return LocalDate._(year, month, day);
  }

  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// The year, for example 2026.
  final int year;

  /// The month, 1 to 12.
  final int month;

  /// The day of the month, 1 to 31.
  final int day;

  /// The month this day belongs to.
  YearMonth get yearMonth => YearMonth(year, month);

  static bool _exists(int year, int month, int day) {
    if (year < 1 || year > 9999 || month < 1 || month > 12 || day < 1) {
      return false;
    }
    return day <= YearMonth(year, month).lastDay.day;
  }

  @override
  int compareTo(LocalDate other) => toString().compareTo(other.toString());

  /// Whether this day comes before [other].
  bool isBefore(LocalDate other) => compareTo(other) < 0;

  /// Whether this day comes after [other].
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `YYYY-MM-DD`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
