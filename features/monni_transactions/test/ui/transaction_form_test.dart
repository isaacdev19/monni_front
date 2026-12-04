import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';
import 'package:monni_transactions/src/ui/transaction_form/date_label.dart';
import 'package:monni_transactions/src/ui/transaction_form/transaction_form.dart';

final _today = LocalDate(2026, 11, 4);

Category _category(String id) => Category(
  id: id,
  name: id,
  kind: EntryKind.expense,
  icon: CategoryIcon.cart,
  sortOrder: 0,
  isArchived: false,
  isDeleted: false,
);

Transaction _saved({
  EntryKind kind = EntryKind.expense,
  String date = '2026-10-20',
  String? note = 'Cena',
  bool isFixed = false,
  String? recurringItemId,
}) => Transaction(
  id: 't1',
  kind: kind,
  amount: const Money(185400),
  categoryId: 'market',
  date: LocalDate.parse(date),
  note: note,
  isFixed: isFixed,
  recurringItemId: recurringItemId,
  createdAt: DateTime.utc(2026, 10, 20),
  updatedAt: DateTime.utc(2026, 10, 20),
  deletedAt: null,
);

TransactionForm _payment({String date = '2026-10-20'}) =>
    TransactionForm.fromTransaction(
      _saved(date: date, isFixed: true, recurringItemId: 'rent'),
    );

void main() {
  group('TransactionForm.fromTransaction', () {
    test('copies the saved fields and is ready to save', () {
      final form = TransactionForm.fromTransaction(_saved());

      expect(form.kind, EntryKind.expense);
      expect(form.amount, const Money(185400));
      expect(form.categoryId, 'market');
      expect(form.date, LocalDate(2026, 10, 20));
      expect(form.note, 'Cena');
      expect(form.isFixed, isFalse);
      expect(form.isEditing, isTrue);
      expect(form.isRecurringPayment, isFalse);
      expect(form.canSave, isTrue);
      expect(TransactionForm.fromTransaction(_saved(note: null)).note, '');
    });

    test('the kind is locked while editing', () {
      final income = TransactionForm.fromTransaction(
        _saved(kind: EntryKind.income),
      );

      final tried = income.withKind(EntryKind.expense);

      expect(tried.kind, EntryKind.income);
      expect(tried.categoryId, 'market');
      expect(
        tried.withAmount(const Money(5)).withKind(EntryKind.expense).kind,
        EntryKind.income,
      );
    });

    test('edits keep the edit mode and the recurring item', () {
      final edited = _payment()
          .withAmount(const Money(1300000))
          .withCategory('home')
          .withDate(LocalDate(2026, 10, 31))
          .withNote('Octubre');

      expect(edited.isEditing, isTrue);
      expect(edited.recurringItemId, 'rent');
      final input = edited.toInput();
      expect(input.recurringItemId, 'rent');
      expect(input.isFixed, isTrue);
      expect(input.amount, const Money(1300000));
      expect(input.date, LocalDate(2026, 10, 31));
      expect(input.kind, EntryKind.expense);
    });

    test('a plain transaction can move to another month', () {
      final form = TransactionForm.fromTransaction(_saved());

      expect(
        form.withDate(LocalDate(2026, 11, 2)).date,
        LocalDate(2026, 11, 2),
      );
      expect(form.toInput().recurringItemId, isNull);
    });

    test('a recurring payment ignores a day of another month', () {
      final form = _payment();

      expect(form.withDate(LocalDate(2026, 11, 1)).date, form.date);
      expect(form.withDate(LocalDate(2026, 9, 30)).date, form.date);
      expect(
        form.withDate(LocalDate(2026, 10, 1)).date,
        LocalDate(2026, 10, 1),
      );
    });

    test('a recurring payment stays fixed', () {
      final form = _payment();

      expect(form.withFixed(value: false).isFixed, isTrue);
      expect(form.withFixed(value: false).toInput().isFixed, isTrue);
    });

    test('a plain fixed expense can stop being fixed', () {
      final form = TransactionForm.fromTransaction(_saved(isFixed: true));

      expect(form.withFixed(value: false).toInput().isFixed, isFalse);
    });
  });

  group('dateRange', () {
    test('a plain transaction: from the year 2000 up to today', () {
      final range = TransactionForm.fromTransaction(_saved()).dateRange(_today);

      expect(range.first, LocalDate(2000, 1, 1));
      expect(range.last, _today);
      expect(TransactionForm.initial(_today).dateRange(_today).last, _today);
    });

    test('a payment of a past month: the whole month', () {
      final range = _payment().dateRange(_today);

      expect(range.first, LocalDate(2026, 10, 1));
      expect(range.last, LocalDate(2026, 10, 31));
    });

    test('a payment of this month: from the 1st up to today', () {
      final range = _payment(date: '2026-11-03').dateRange(_today);

      expect(range.first, LocalDate(2026, 11, 1));
      expect(range.last, _today);
    });

    test('a short month ends on its last day', () {
      final range = _payment(date: '2027-02-10')
          .dateRange(LocalDate(2027, 3, 15));

      expect(range.last, LocalDate(2027, 2, 28));
    });

    test('a clock moved back before the month: only its first day', () {
      final range = _payment(date: '2026-12-05').dateRange(_today);

      expect(range.first, LocalDate(2026, 12, 1));
      expect(range.last, LocalDate(2026, 12, 1));
    });

    test('the picker starts on the date, moved into the range', () {
      expect(_payment().pickerInitialDate(_today), LocalDate(2026, 10, 20));
      expect(
        _payment(date: '2026-12-05').pickerInitialDate(_today),
        LocalDate(2026, 12, 1),
      );
      expect(
        TransactionForm.fromTransaction(_saved(date: '2026-11-20'))
            .pickerInitialDate(_today),
        _today,
      );
    });
  });

  group('withKeptCategory', () {
    test('adds the kept category at the end when it is missing', () {
      final offered = [_category('a'), _category('b')];
      final archived = _category('old');

      expect(withKeptCategory(offered, archived).map((c) => c.id), [
        'a',
        'b',
        'old',
      ]);
    });

    test('leaves the list alone when it is there or there is none', () {
      final offered = [_category('a'), _category('b')];

      expect(withKeptCategory(offered, _category('b')), same(offered));
      expect(withKeptCategory(offered, null), same(offered));
    });
  });

  group('TransactionForm', () {
    test('starts as an expense of today with nothing chosen', () {
      final form = TransactionForm.initial(_today);

      expect(form.kind, EntryKind.expense);
      expect(form.amount, isNull);
      expect(form.categoryId, isNull);
      expect(form.date, _today);
      expect(form.note, '');
      expect(form.isFixed, isFalse);
      expect(form.canSave, isFalse);
    });

    test('can save only with an amount above zero and a category', () {
      final form = TransactionForm.initial(_today);

      expect(form.withAmount(const Money(1)).canSave, isFalse);
      expect(form.withCategory('c').canSave, isFalse);
      expect(form.withAmount(Money.zero).withCategory('c').canSave, isFalse);
      expect(form.withAmount(const Money(1)).withCategory('c').canSave, isTrue);
      expect(
        form
            .withAmount(const Money(1))
            .withCategory('c')
            .withCategory(null)
            .canSave,
        isFalse,
      );
    });

    test('switching the kind clears the category and the fixed flag', () {
      final form = TransactionForm.initial(_today)
          .withAmount(const Money(5000))
          .withCategory('c')
          .withFixed(value: true)
          .withKind(EntryKind.income);

      expect(form.kind, EntryKind.income);
      expect(form.categoryId, isNull);
      expect(form.isFixed, isFalse);
      expect(form.amount, const Money(5000));
    });

    test('the same kind keeps everything', () {
      final form = TransactionForm.initial(_today)
          .withCategory('c')
          .withKind(EntryKind.expense);

      expect(form.categoryId, 'c');
    });

    test('incomes cannot be fixed', () {
      final form = TransactionForm.initial(_today)
          .withKind(EntryKind.income)
          .withFixed(value: true);

      expect(form.isFixed, isFalse);
    });

    test('toInput builds the repository input', () {
      final expense = TransactionForm.initial(_today)
          .withAmount(const Money(185400))
          .withCategory('market')
          .withDate(LocalDate(2026, 11, 3))
          .withNote('  Mercado  ')
          .withFixed(value: true)
          .toInput();

      expect(expense.kind, EntryKind.expense);
      expect(expense.amount, const Money(185400));
      expect(expense.categoryId, 'market');
      expect(expense.date, LocalDate(2026, 11, 3));
      expect(expense.note, '  Mercado  ');
      expect(expense.isFixed, isTrue);
      expect(expense.recurringItemId, isNull);

      final income = TransactionForm.initial(_today)
          .withKind(EntryKind.income)
          .withAmount(const Money(3800000))
          .withCategory('salary')
          .toInput();
      expect(income.kind, EntryKind.income);
      expect(income.isFixed, isFalse);
    });
  });

  group('visibleCategories', () {
    final all = [for (final id in 'abcdef'.split('')) _category(id)];

    test('shows the first four', () {
      expect(visibleCategories(all, null).map((c) => c.id), 'abcd'.split(''));
      expect(visibleCategories(all, 'b').map((c) => c.id), 'abcd'.split(''));
    });

    test('a selected category further down takes the fourth place', () {
      expect(visibleCategories(all, 'f').map((c) => c.id), 'abcf'.split(''));
    });

    test('fewer than four, or an unknown selection, show what there is', () {
      expect(visibleCategories(all.take(2).toList(), 'z'), hasLength(2));
      expect(visibleCategories(all, 'z').map((c) => c.id), 'abcd'.split(''));
    });
  });

  group('dateLabel', () {
    late AppLocalizations l10n;

    // Real delegates load the Spanish date data used by the ARB formats.
    Future<void> load(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              l10n = context.l10n;
              return const SizedBox();
            },
          ),
        ),
      );
    }

    testWidgets('today, yesterday, this year and another year', (tester) async {
      await load(tester);

      expect(dateLabel(_today, _today, l10n), 'Hoy, 4 de noviembre');
      expect(
        dateLabel(LocalDate(2026, 11, 3), _today, l10n),
        'Ayer, 3 de noviembre',
      );
      expect(dateLabel(LocalDate(2026, 10, 28), _today, l10n), '28 de octubre');
      expect(
        dateLabel(LocalDate(2025, 12, 30), _today, l10n),
        '30 de diciembre de 2025',
      );
    });

    testWidgets('yesterday crosses the month and the year', (tester) async {
      await load(tester);

      expect(
        dateLabel(LocalDate(2026, 10, 31), LocalDate(2026, 11, 1), l10n),
        'Ayer, 31 de octubre',
      );
      expect(
        dateLabel(LocalDate(2026, 12, 31), LocalDate(2027, 1, 1), l10n),
        'Ayer, 31 de diciembre',
      );
    });
  });
}
