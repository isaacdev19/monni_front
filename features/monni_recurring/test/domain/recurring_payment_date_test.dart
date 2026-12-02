import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

void main() {
  test('the current month: today', () {
    expect(
      RecurringPaymentDate.of(YearMonth(2026, 11), LocalDate(2026, 11, 3)),
      LocalDate(2026, 11, 3),
    );
  });

  test('a past month: its last day (paying November on December 1)', () {
    expect(
      RecurringPaymentDate.of(YearMonth(2026, 11), LocalDate(2026, 12, 1)),
      LocalDate(2026, 11, 30),
    );
  });

  test('across the new year: December 2026 paid on January 2, 2027', () {
    expect(
      RecurringPaymentDate.of(YearMonth(2026, 12), LocalDate(2027, 1, 2)),
      LocalDate(2026, 12, 31),
    );
  });

  test('a past leap February: the 29th', () {
    expect(
      RecurringPaymentDate.of(YearMonth(2028, 2), LocalDate(2028, 3, 1)),
      LocalDate(2028, 2, 29),
    );
  });

  test('a month that has not started: null', () {
    expect(
      RecurringPaymentDate.of(YearMonth(2026, 12), LocalDate(2026, 11, 15)),
      isNull,
    );
  });
}
