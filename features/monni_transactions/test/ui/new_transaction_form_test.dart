import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/ui/new_transaction/date_label.dart';
import 'package:monni_transactions/src/ui/new_transaction/new_transaction_form.dart';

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

void main() {
  group('NewTransactionForm', () {
    test('starts as an expense of today with nothing chosen', () {
      final form = NewTransactionForm.initial(_today);

      expect(form.kind, EntryKind.expense);
      expect(form.amount, isNull);
      expect(form.categoryId, isNull);
      expect(form.date, _today);
      expect(form.note, '');
      expect(form.isFixed, isFalse);
      expect(form.canSave, isFalse);
    });

    test('can save only with an amount above zero and a category', () {
      final form = NewTransactionForm.initial(_today);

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
      final form = NewTransactionForm.initial(_today)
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
      final form = NewTransactionForm.initial(_today)
          .withCategory('c')
          .withKind(EntryKind.expense);

      expect(form.categoryId, 'c');
    });

    test('incomes cannot be fixed', () {
      final form = NewTransactionForm.initial(_today)
          .withKind(EntryKind.income)
          .withFixed(value: true);

      expect(form.isFixed, isFalse);
    });

    test('toInput builds the repository input', () {
      final expense = NewTransactionForm.initial(_today)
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

      final income = NewTransactionForm.initial(_today)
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
