import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  test('parses YYYY-MM and rejects 2026-13, 2026-1, 2026-00', () {
    expect(YearMonth.parse('2026-11'), YearMonth(2026, 11));
    for (final text in ['2026-13', '2026-1', '2026-00', '2026-11-01', '']) {
      expect(() => YearMonth.parse(text), throwsFormatException, reason: text);
    }
    expect(() => YearMonth(2026, 0), throwsArgumentError);
  });

  test('firstDay and lastDay, including February in leap and common years', () {
    expect(YearMonth(2026, 11).firstDay, LocalDate(2026, 11, 1));
    expect(YearMonth(2026, 11).lastDay, LocalDate(2026, 11, 30));
    expect(YearMonth(2026, 12).lastDay, LocalDate(2026, 12, 31));
    expect(YearMonth(2026, 2).lastDay.day, 28);
    expect(YearMonth(2028, 2).lastDay.day, 29);
    expect(YearMonth(2000, 2).lastDay.day, 29);
    expect(YearMonth(2100, 2).lastDay.day, 28);
  });

  test('next and previous cross the year (2026-12 -> 2027-01 -> 2026-12)', () {
    expect(YearMonth(2026, 12).next, YearMonth(2027, 1));
    expect(YearMonth(2027, 1).previous, YearMonth(2026, 12));
    expect(YearMonth(2026, 5).next, YearMonth(2026, 6));
    expect(YearMonth(2026, 5).previous, YearMonth(2026, 4));
  });

  test("contains days on both edges, not the next month's first day", () {
    final november = YearMonth(2026, 11);

    expect(november.contains(LocalDate(2026, 11, 1)), isTrue);
    expect(november.contains(LocalDate(2026, 11, 30)), isTrue);
    expect(november.contains(LocalDate(2026, 10, 31)), isFalse);
    expect(november.contains(LocalDate(2026, 12, 1)), isFalse);
    expect(november.contains(LocalDate(2025, 11, 15)), isFalse);
  });

  test('orders chronologically and prints YYYY-MM', () {
    final months = [YearMonth(2027, 1), YearMonth(2026, 12), YearMonth(2026, 2)]
      ..sort();

    expect(months.map((m) => m.toString()), ['2026-02', '2026-12', '2027-01']);
    expect(YearMonth.of(LocalDate(2026, 11, 30)), YearMonth(2026, 11));
  });
}
