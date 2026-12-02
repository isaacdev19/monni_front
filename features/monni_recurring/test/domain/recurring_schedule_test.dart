import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

LocalDate _due(int day, int year, int month) =>
    RecurringSchedule.dueDate(day, YearMonth(year, month));

void main() {
  group('day 31 in every month of 2026', () {
    for (final (month, expected) in [
      (1, 31),
      (2, 28),
      (3, 31),
      (4, 30),
      (5, 31),
      (6, 30),
      (7, 31),
      (8, 31),
      (9, 30),
      (10, 31),
      (11, 30),
      (12, 31),
    ]) {
      test('2026-$month → day $expected', () {
        expect(_due(31, 2026, month), LocalDate(2026, month, expected));
      });
    }
  });

  group('February 2027 (28 days)', () {
    for (final day in [28, 29, 30, 31]) {
      test('day $day → February 28', () {
        expect(_due(day, 2027, 2), LocalDate(2027, 2, 28));
      });
    }
    test('day 27 stays 27', () {
      expect(_due(27, 2027, 2), LocalDate(2027, 2, 27));
    });
  });

  group('February 2028 (leap year, 29 days)', () {
    test('day 28 stays 28', () {
      expect(_due(28, 2028, 2), LocalDate(2028, 2, 28));
    });
    for (final day in [29, 30, 31]) {
      test('day $day → February 29', () {
        expect(_due(day, 2028, 2), LocalDate(2028, 2, 29));
      });
    }
  });

  test('day 30 in a 30-day month stays 30', () {
    expect(_due(30, 2026, 11), LocalDate(2026, 11, 30));
  });

  test('days 1 and 15 never move', () {
    for (var month = 1; month <= 12; month++) {
      expect(_due(1, 2026, month), LocalDate(2026, month, 1));
      expect(_due(15, 2026, month), LocalDate(2026, month, 15));
    }
  });

  test('across the new year: December 2026 and January 2027', () {
    expect(_due(31, 2026, 12), LocalDate(2026, 12, 31));
    expect(_due(31, 2027, 1), LocalDate(2027, 1, 31));
  });

  test('days outside 1 to 31 are a programming error', () {
    expect(() => _due(0, 2026, 11), throwsArgumentError);
    expect(() => _due(32, 2026, 11), throwsArgumentError);
  });
}
