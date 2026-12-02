import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/src/ui/budget_edit/limits_form.dart';

const _ids = ['food', 'transport', 'fun', 'home', 'school', 'health'];

/// Figma 47:1292: five limits (2.500.000 in all) and Salud without one.
LimitsForm _figma() => LimitsForm.start(_ids, const {
  'food': Money(650000),
  'transport': Money(300000),
  'fun': Money(350000),
  'home': Money(800000),
  'school': Money(400000),
});

void main() {
  group('LimitDraft.parse', () {
    for (final (text, draft) in [
      ('', const EmptyDraft()),
      ('   ', const EmptyDraft()),
      ('0', const InvalidDraft()),
      ('1', const AmountDraft(Money(1))),
      ('650.000', const AmountDraft(Money(650000))),
      (r'$ 650.000', const AmountDraft(Money(650000))),
      ('999.999.999.999', const AmountDraft(Money(999999999999))),
      ('abc', const InvalidDraft()),
      ('65.00', const InvalidDraft()),
    ]) {
      test('«$text»', () => expect(LimitDraft.parse(text), draft));
    }

    test('only an amount has a limit', () {
      expect(const AmountDraft(Money(5)).limit, const Money(5));
      expect(const EmptyDraft().limit, isNull);
      expect(const InvalidDraft().limit, isNull);
    });
  });

  test('starts with the saved limits as text, empty without one', () {
    final form = _figma();

    expect(form.textOf('food'), '650.000');
    expect(form.textOf('health'), '');
    expect(form.total, const Money(2500000));
    expect(form.hasChanges, isFalse);
    expect(form.canSave, isFalse);
    expect(form.changes, isEmpty);
  });

  test('the total follows the fields while typing', () {
    final form = _figma().withText('transport', '400.000');

    expect(form.total, const Money(2600000));
    expect(form.changes, {'transport': const Money(400000)});
    expect(form.canSave, isTrue);
  });

  test('0 is an error: out of the total and saving is off', () {
    final form = _figma().withText('transport', '0');

    expect(form.hasError('transport'), isTrue);
    expect(form.hasErrors, isTrue);
    expect(form.total, const Money(2200000));
    expect(form.hasChanges, isTrue);
    expect(form.canSave, isFalse);
    expect(form.changes, isEmpty);
  });

  test('fixing the 0 turns saving back on', () {
    final form = _figma()
        .withText('transport', '0')
        .withText('transport', '350.000');

    expect(form.hasErrors, isFalse);
    expect(form.canSave, isTrue);
  });

  test('emptying a field removes that limit', () {
    final form = _figma().withText('home', '');

    expect(form.changes, {'home': null});
    expect(form.total, const Money(1700000));
  });

  test('a new limit for a category without one', () {
    final form = _figma().withText('health', '100.000');

    expect(form.changes, {'health': const Money(100000)});
  });

  test('typing the saved value back is no change', () {
    final form = _figma()
        .withText('food', '700.000')
        .withText('food', '650.000');

    expect(form.hasChanges, isFalse);
    expect(form.changes, isEmpty);
  });

  test('only what changed is saved, several at once', () {
    final form = _figma()
        .withText('food', '700.000')
        .withText('home', '')
        .withText('health', '85.000');

    expect(form.changes, {
      'food': const Money(700000),
      'home': null,
      'health': const Money(85000),
    });
  });

  test('every field empty clears a month that had limits', () {
    var form = _figma();
    for (final id in _ids) {
      form = form.withText(id, '');
    }

    expect(form.clearsEverything, isTrue);
    expect(form.changes, hasLength(5));
    expect(form.total, Money.zero);
  });

  test('a month that had no limits is not «cleared»', () {
    final form = LimitsForm.start(_ids, const {});

    expect(form.clearsEverything, isFalse);
    expect(form.canSave, isFalse);
  });
}
