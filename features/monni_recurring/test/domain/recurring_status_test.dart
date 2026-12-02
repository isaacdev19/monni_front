import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

final _due = LocalDate(2026, 11, 5);

RecurringStatus _status(LocalDate today, {bool isPaid = false}) =>
    RecurringStatus.of(dueDate: _due, today: today, isPaid: isPaid);

void main() {
  group('due on November 5, 2026, not paid', () {
    test('the day before: pending', () {
      expect(_status(LocalDate(2026, 11, 4)), RecurringStatus.pending);
    });

    test('that day: due today', () {
      expect(_status(LocalDate(2026, 11, 5)), RecurringStatus.dueToday);
    });

    test('the day after: overdue', () {
      expect(_status(LocalDate(2026, 11, 6)), RecurringStatus.overdue);
    });
  });

  test('paid wins on any day', () {
    for (final day in [4, 5, 6]) {
      expect(
        _status(LocalDate(2026, 11, day), isPaid: true),
        RecurringStatus.paid,
      );
    }
  });

  test('a past month without a payment is overdue', () {
    expect(
      RecurringStatus.of(
        dueDate: LocalDate(2026, 10, 5),
        today: LocalDate(2026, 11, 15),
        isPaid: false,
      ),
      RecurringStatus.overdue,
    );
  });

  test('a future month is pending', () {
    expect(
      RecurringStatus.of(
        dueDate: LocalDate(2026, 12, 5),
        today: LocalDate(2026, 11, 15),
        isPaid: false,
      ),
      RecurringStatus.pending,
    );
  });

  test('day 31 in November: due today on the 30th, overdue on December 1', () {
    final due = RecurringSchedule.dueDate(31, YearMonth(2026, 11));

    expect(
      RecurringStatus.of(
        dueDate: due,
        today: LocalDate(2026, 11, 30),
        isPaid: false,
      ),
      RecurringStatus.dueToday,
    );
    expect(
      RecurringStatus.of(
        dueDate: due,
        today: LocalDate(2026, 12, 1),
        isPaid: false,
      ),
      RecurringStatus.overdue,
    );
  });

  test('across the new year: due December 31, seen on January 1', () {
    expect(
      RecurringStatus.of(
        dueDate: LocalDate(2026, 12, 31),
        today: LocalDate(2027, 1, 1),
        isPaid: false,
      ),
      RecurringStatus.overdue,
    );
  });
}
