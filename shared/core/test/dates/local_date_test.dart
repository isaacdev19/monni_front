import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  test('parses a valid YYYY-MM-DD', () {
    final day = LocalDate.parse('2026-11-30');

    expect((day.year, day.month, day.day), (2026, 11, 30));
    expect(day, LocalDate(2026, 11, 30));
  });

  test('rejects malformed text and impossible days '
      '(2026-02-30, 2026-1-5, 2026-13-01)', () {
    for (final text in [
      '2026-02-30',
      '2026-1-5',
      '2026-13-01',
      '2026-11-00',
      '2026-04-31',
      '30/11/2026',
      '2026-11-30T00:00',
      '',
    ]) {
      expect(() => LocalDate.parse(text), throwsFormatException, reason: text);
    }
    expect(() => LocalDate(2026, 2, 30), throwsArgumentError);
  });

  test('accepts Feb 29 only in leap years (2028, 2000; not 2026, 2100)', () {
    expect(LocalDate.parse('2028-02-29').day, 29);
    expect(LocalDate.parse('2000-02-29').day, 29);
    expect(() => LocalDate.parse('2026-02-29'), throwsFormatException);
    expect(() => LocalDate.parse('2100-02-29'), throwsFormatException);
  });

  test('fromDateTime keeps the local calendar day, never UTC', () {
    // 9 p.m. local on Nov 30 is Dec 1 in UTC west of Greenwich (Bogotá is
    // UTC-5); the day must stay Nov 30.
    final evening = DateTime(2026, 11, 30, 21, 15);

    expect(LocalDate.fromDateTime(evening), LocalDate(2026, 11, 30));
    expect(
      LocalDate.fromDateTime(DateTime.utc(2026, 12, 1, 2)),
      LocalDate(2026, 12, 1),
    );
  });

  test('orders chronologically and round trips toString', () {
    final days = [
      LocalDate(2027, 1, 1),
      LocalDate(2026, 11, 30),
      LocalDate(2026, 12, 31),
      LocalDate(2026, 2, 3),
    ]..sort();

    expect(days.map((d) => d.toString()), [
      '2026-02-03',
      '2026-11-30',
      '2026-12-31',
      '2027-01-01',
    ]);
    for (final day in days) {
      expect(LocalDate.parse(day.toString()), day);
    }
    expect(LocalDate(2026, 11, 30).isBefore(LocalDate(2026, 12, 1)), isTrue);
    expect(LocalDate(2026, 12, 1).isAfter(LocalDate(2026, 11, 30)), isTrue);
    expect(LocalDate(2026, 11, 30).yearMonth, YearMonth(2026, 11));
  });
}
