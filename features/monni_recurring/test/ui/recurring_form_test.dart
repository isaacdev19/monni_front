import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_recurring/src/ui/recurring_form/recurring_form.dart';

final _today = LocalDate(2026, 11, 15);

final _rent = RecurringItem(
  id: 'rent',
  name: 'Arriendo',
  kind: EntryKind.expense,
  amount: const Money(1250000),
  categoryId: 'home',
  dayOfMonth: 31,
  startMonth: YearMonth(2026, 11),
  endMonth: YearMonth(2027, 6),
);

RecurringForm _valid() =>
    RecurringForm.create(_today)
        .withName('Arriendo')
        .withAmount('1.250.000')
        .withCategory('home')
        .withDay('5');

void main() {
  group('a new form', () {
    test('opens empty, from this month, active, without errors shown', () {
      final form = RecurringForm.create(_today);

      expect(form.nameText, isEmpty);
      expect(form.amountText, isEmpty);
      expect(form.categoryId, isNull);
      expect(form.dayText, isEmpty);
      expect(form.startMonth, YearMonth(2026, 11));
      expect(form.endMonth, isNull);
      expect(form.isActive, isTrue);
      for (final field in RecurringField.values) {
        expect(form.errorOf(field), isNull, reason: field.name);
      }
      expect(form.canSave, isFalse);
      expect(form.hasChanges, isFalse);
    });

    test('the empty fields break their rules even before being touched', () {
      expect(RecurringForm.create(_today).problems, {
        RecurringProblem.nameEmpty,
        RecurringProblem.amountNotPositive,
        RecurringProblem.dayOutOfRange,
      });
    });

    test('every field filled: it can be saved', () {
      final form = _valid();

      expect(form.problems, isEmpty);
      expect(form.canSave, isTrue);
      expect(form.hasChanges, isTrue);
    });

    test('without a category it cannot be saved, and shows no error', () {
      final form = _valid().withCategory(null);

      expect(form.problems, isEmpty);
      expect(form.canSave, isFalse);
      expect(form.errorOf(RecurringField.category), isNull);
    });
  });

  group('errors', () {
    test('the name: once typed and emptied, or left empty', () {
      final form = RecurringForm.create(_today);

      expect(
        form.withName('A').withName('  ').errorOf(RecurringField.name),
        RecurringProblem.nameEmpty,
      );
      expect(
        form.touch(RecurringField.name).errorOf(RecurringField.name),
        RecurringProblem.nameEmpty,
      );
      expect(form.withName('Arriendo').errorOf(RecurringField.name), isNull);
    });

    test('a name over 40 characters', () {
      final form = RecurringForm.create(_today).withName('a' * 41);

      expect(form.errorOf(RecurringField.name), RecurringProblem.nameTooLong);
      expect(
        RecurringForm.create(_today)
            .withName('a' * 40)
            .errorOf(RecurringField.name),
        isNull,
      );
    });

    test('the amount: 0 at once, empty once left', () {
      final form = RecurringForm.create(_today);

      expect(
        form.withAmount('0').errorOf(RecurringField.amount),
        RecurringProblem.amountNotPositive,
      );
      expect(form.errorOf(RecurringField.amount), isNull);
      expect(
        form.touch(RecurringField.amount).errorOf(RecurringField.amount),
        RecurringProblem.amountNotPositive,
      );
      expect(form.withAmount('5').errorOf(RecurringField.amount), isNull);
      expect(form.withAmount('5').amount, const Money(5));
    });

    test('the day: 0 and 32 are out, 1 and 31 are in, empty once left', () {
      final form = RecurringForm.create(_today);

      for (final day in ['0', '32', '99']) {
        expect(
          form.withDay(day).errorOf(RecurringField.day),
          RecurringProblem.dayOutOfRange,
          reason: day,
        );
      }
      for (final day in ['1', '31']) {
        expect(
          form.withDay(day).errorOf(RecurringField.day),
          isNull,
          reason: day,
        );
      }
      expect(form.errorOf(RecurringField.day), isNull);
      expect(
        form.touch(RecurringField.day).errorOf(RecurringField.day),
        RecurringProblem.dayOutOfRange,
      );
    });

    test('«Hasta» before «Desde» shows on «Hasta» and blocks saving; the '
        'same month or no end is fine', () {
      final before = _valid()
          .withEnd(YearMonth(2027, 3))
          .withStart(YearMonth(2027, 4));

      expect(
        before.errorOf(RecurringField.end),
        RecurringProblem.endBeforeStart,
      );
      expect(before.errorOf(RecurringField.start), isNull);
      expect(before.canSave, isFalse);
      expect(before.withEnd(YearMonth(2027, 4)).canSave, isTrue);
      expect(before.withEnd(null).errorOf(RecurringField.end), isNull);
      expect(before.withEnd(null).canSave, isTrue);
    });

    test('an error of one field does not show on another', () {
      final form = RecurringForm.create(_today).withDay('32');

      expect(form.errorOf(RecurringField.day), RecurringProblem.dayOutOfRange);
      expect(form.errorOf(RecurringField.name), isNull);
      expect(form.errorOf(RecurringField.amount), isNull);
    });
  });

  group('editing', () {
    test('opens with the saved values, unchanged and ready to save', () {
      final form = RecurringForm.edit(_rent);

      expect(form.nameText, 'Arriendo');
      expect(form.amountText, '1.250.000');
      expect(form.categoryId, 'home');
      expect(form.dayText, '31');
      expect(form.startMonth, YearMonth(2026, 11));
      expect(form.endMonth, YearMonth(2027, 6));
      expect(form.isActive, isTrue);
      expect(form.hasChanges, isFalse);
      expect(form.canSave, isTrue);
    });

    test('a change and back to the saved value: no changes', () {
      final form = RecurringForm.edit(_rent);

      expect(form.withAmount('1.300.000').hasChanges, isTrue);
      expect(
        form.withAmount('1.300.000').withAmount('1.250.000').hasChanges,
        isFalse,
      );
      expect(form.withEnd(null).hasChanges, isTrue);
      expect(form.withCategory('food').hasChanges, isTrue);
      expect(form.touch(RecurringField.name).hasChanges, isFalse);
    });

    test('«Activo»: a change of its own', () {
      final paused = RecurringForm.edit(_rent).withActive(active: false);

      expect(paused.isActive, isFalse);
      expect(paused.activeChanged, isTrue);
      expect(paused.hasChanges, isTrue);
      expect(RecurringForm.edit(_rent).activeChanged, isFalse);
      expect(paused.withActive(active: true).hasChanges, isFalse);
    });
  });

  group('toInput', () {
    test('the amount in pesos, the day as a number and the months', () {
      final input = _valid().withEnd(YearMonth(2027, 1)).toInput();

      expect(input.name, 'Arriendo');
      expect(input.amount, const Money(1250000));
      expect(input.categoryId, 'home');
      expect(input.dayOfMonth, 5);
      expect(input.startMonth, YearMonth(2026, 11));
      expect(input.endMonth, YearMonth(2027, 1));
    });

    test('refuses a form that cannot be saved', () {
      expect(() => RecurringForm.create(_today).toInput(), throwsStateError);
    });
  });
}
