import 'package:core/src/dates/local_date.dart';

/// A calendar month: `2026-11`. Stored as text `YYYY-MM`.
final class YearMonth implements Comparable<YearMonth> {
  /// Creates the month. Throws [ArgumentError] unless [month] is 1 to 12
  /// and [year] is 1 to 9999.
  YearMonth(this.year, this.month) {
    if (year < 1 || year > 9999 || month < 1 || month > 12) {
      throw ArgumentError('Not a month: $year-$month.');
    }
  }

  /// The month of [day].
  factory YearMonth.of(LocalDate day) => YearMonth(day.year, day.month);

  /// Parses `YYYY-MM`. Throws [FormatException] for any other shape.
  factory YearMonth.parse(String text) {
    final match = _pattern.firstMatch(text);
    final month = match == null ? 0 : int.parse(match[2]!);
    if (match == null || month < 1 || month > 12) {
      throw FormatException('Expected YYYY-MM.', text);
    }
    return YearMonth(int.parse(match[1]!), month);
  }

  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})$');

  /// The year, for example 2026.
  final int year;

  /// The month, 1 to 12.
  final int month;

  /// The first day of the month.
  LocalDate get firstDay => LocalDate(year, month, 1);

  /// The last day of the month: 28 to 31, leap years included.
  LocalDate get lastDay =>
      LocalDate.fromDateTime(DateTime.utc(year, month + 1, 0));

  /// The following month; December goes to January of the next year.
  YearMonth get next =>
      month == 12 ? YearMonth(year + 1, 1) : YearMonth(year, month + 1);

  /// The previous month; January goes to December of the previous year.
  YearMonth get previous =>
      month == 1 ? YearMonth(year - 1, 12) : YearMonth(year, month - 1);

  /// Whether [day] falls in this month.
  bool contains(LocalDate day) => day.year == year && day.month == month;

  @override
  int compareTo(YearMonth other) => toString().compareTo(other.toString());

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  /// `YYYY-MM`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
}
