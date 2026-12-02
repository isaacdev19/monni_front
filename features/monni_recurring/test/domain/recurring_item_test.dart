import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

final _nov = YearMonth(2026, 11);

RecurringItem _item({
  required YearMonth start,
  YearMonth? end,
  bool isActive = true,
  int dayOfMonth = 5,
}) => RecurringItem(
  id: 'rent',
  name: 'Arriendo',
  kind: EntryKind.expense,
  amount: const Money(1250000),
  categoryId: 'home',
  dayOfMonth: dayOfMonth,
  startMonth: start,
  endMonth: end,
  isActive: isActive,
);

void main() {
  group('appliesTo', () {
    test('starts and ends the same month: only that month', () {
      final item = _item(start: _nov, end: _nov);

      expect(item.appliesTo(_nov), isTrue);
      expect(item.appliesTo(_nov.previous), isFalse);
      expect(item.appliesTo(_nov.next), isFalse);
    });

    test('ended the month before: not this month', () {
      final item = _item(start: YearMonth(2026, 1), end: YearMonth(2026, 10));

      expect(item.appliesTo(YearMonth(2026, 10)), isTrue);
      expect(item.appliesTo(_nov), isFalse);
    });

    test('starts next month: not this month', () {
      expect(_item(start: _nov.next).appliesTo(_nov), isFalse);
    });

    test('no end: every month from the start on', () {
      final item = _item(start: _nov);

      expect(item.appliesTo(_nov), isTrue);
      expect(item.appliesTo(YearMonth(2099, 12)), isTrue);
      expect(item.appliesTo(_nov.previous), isFalse);
    });

    test('across the new year: 2026-12 to 2027-01', () {
      final item = _item(start: YearMonth(2026, 12), end: YearMonth(2027, 1));

      expect(item.appliesTo(YearMonth(2026, 11)), isFalse);
      expect(item.appliesTo(YearMonth(2026, 12)), isTrue);
      expect(item.appliesTo(YearMonth(2027, 1)), isTrue);
      expect(item.appliesTo(YearMonth(2027, 2)), isFalse);
    });

    test('paused: no month, even inside its range', () {
      final item = _item(start: YearMonth(2026, 1), isActive: false);

      expect(item.appliesTo(_nov), isFalse);
      expect(item.appliesTo(YearMonth(2026, 1)), isFalse);
    });

    test('end before start (never saved): no month, without throwing', () {
      final item = _item(start: YearMonth(2026, 12), end: _nov);

      for (final month in [_nov, YearMonth(2026, 12), YearMonth(2027, 1)]) {
        expect(item.appliesTo(month), isFalse);
      }
    });
  });

  group('dueDateIn', () {
    test('day 31 falls on November 30', () {
      expect(
        _item(start: _nov, dayOfMonth: 31).dueDateIn(_nov),
        LocalDate(2026, 11, 30),
      );
    });

    test('day 5 falls on the 5th', () {
      expect(_item(start: _nov).dueDateIn(_nov), LocalDate(2026, 11, 5));
    });
  });

  test('equal by value', () {
    expect(_item(start: _nov), _item(start: _nov));
    expect(_item(start: _nov), isNot(_item(start: _nov, isActive: false)));
  });
}
