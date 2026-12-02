import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

MonthPace _pace(int year, int month, int day) =>
    MonthPace.of(YearMonth(year, month), LocalDate(year, month, day));

void main() {
  group('days in the month', () {
    for (final (year, month, days, label) in [
      (2027, 2, 28, 'February 2027'),
      (2028, 2, 29, 'February 2028 (leap)'),
      (2026, 11, 30, 'November 2026'),
      (2026, 12, 31, 'December 2026'),
      (2027, 1, 31, 'January 2027'),
    ]) {
      test('$label has $days: day 1 and the last day', () {
        final first = _pace(year, month, 1);
        final last = _pace(year, month, days);

        expect(first.daysInMonth, days);
        expect(first.elapsedDays, 1);
        expect(last.elapsedDays, days);
        expect(last.tenthsOfPercent, 1000);
        expect(last.isCurrent, isTrue);
        expect(last.isPast, isFalse);
      });
    }
  });

  test('15 of 30 days is 50 %', () {
    final pace = _pace(2026, 11, 15);

    expect((pace.elapsedDays, pace.daysInMonth), (15, 30));
    expect(pace.tenthsOfPercent, 500);
  });

  test('February 14, 2028 is 14 of 29: 48,3 %', () {
    expect(_pace(2028, 2, 14).tenthsOfPercent, 483);
  });

  test('February 29, 2028 closes the leap month', () {
    final pace = _pace(2028, 2, 29);

    expect((pace.elapsedDays, pace.daysInMonth), (29, 29));
    expect(pace.tenthsOfPercent, 1000);
  });

  test('December 31 is the whole of December', () {
    final pace = _pace(2026, 12, 31);

    expect((pace.elapsedDays, pace.daysInMonth), (31, 31));
    expect(pace.isCurrent, isTrue);
  });

  test('January 1 is 1 of 31: 3,2 %', () {
    final pace = _pace(2027, 1, 1);

    expect(pace.tenthsOfPercent, 32);
    expect(pace.isCurrent, isTrue);
  });

  test('a past month is fully elapsed', () {
    final pace = MonthPace.of(YearMonth(2026, 10), LocalDate(2026, 11, 4));

    expect((pace.elapsedDays, pace.daysInMonth), (31, 31));
    expect(pace.tenthsOfPercent, 1000);
    expect(pace.isPast, isTrue);
    expect(pace.isCurrent, isFalse);
  });

  test('last year\'s December seen on January 1 is past', () {
    final pace = MonthPace.of(YearMonth(2026, 12), LocalDate(2027, 1, 1));

    expect(pace.isPast, isTrue);
    expect(pace.elapsedDays, 31);
  });

  test('a future month has not started', () {
    final pace = MonthPace.of(YearMonth(2026, 12), LocalDate(2026, 11, 4));

    expect((pace.elapsedDays, pace.daysInMonth), (0, 31));
    expect(pace.tenthsOfPercent, 0);
    expect(pace.isFuture, isTrue);
  });

  test('tenths round half up', () {
    // 1/30 = 3.333 % → 33; 2/30 = 6.666 % → 67.
    expect(_pace(2026, 11, 1).tenthsOfPercent, 33);
    expect(_pace(2026, 11, 2).tenthsOfPercent, 67);
    // 7/28 = 25 % exactly.
    expect(_pace(2027, 2, 7).tenthsOfPercent, 250);
  });

  test('equality and toString', () {
    expect(_pace(2026, 11, 15), _pace(2026, 11, 15));
    expect(_pace(2026, 11, 15), isNot(_pace(2026, 11, 16)));
    expect(
      _pace(2026, 11, 15).toString(),
      'MonthPace(2026-11, 15/30, current)',
    );
  });
}
