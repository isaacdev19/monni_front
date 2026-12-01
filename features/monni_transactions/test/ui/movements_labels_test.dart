import 'package:core/core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/ui/movements/day_label.dart';
import 'package:monni_transactions/src/ui/movements/movement_row_text.dart';

import '../support/transactions.dart';

final _l10n = lookupAppLocalizations(const Locale('es'));

Category _category(String name, EntryKind kind) => Category(
  id: 'category',
  name: name,
  kind: kind,
  icon: CategoryIcon.cart,
  sortOrder: 0,
  isArchived: false,
  isDeleted: false,
);

void main() {
  // Loads the Spanish date names, as MaterialApp does in the app.
  setUpAll(() async {
    const es = Locale('es');
    for (final delegate in AppLocalizations.localizationsDelegates) {
      if (delegate.isSupported(es)) await delegate.load(es);
    }
  });

  group('dayLabel', () {
    final today = LocalDate(2026, 11, 4);
    String label(LocalDate date, [LocalDate? on]) =>
        dayLabel(date, on ?? today, _l10n);

    test('today and yesterday', () {
      expect(label(today), 'Hoy');
      expect(label(LocalDate(2026, 11, 3)), 'Ayer');
    });

    test('another day of the year has no year', () {
      expect(label(LocalDate(2026, 11, 2)), '2 de noviembre');
      expect(label(LocalDate(2026, 1, 15)), '15 de enero');
    });

    test('a day of another year shows it', () {
      expect(label(LocalDate(2025, 12, 30)), '30 de diciembre de 2025');
    });

    test('on the 1st, yesterday is the last day of the previous month', () {
      final first = LocalDate(2026, 12, 1);
      expect(label(LocalDate(2026, 11, 30), first), 'Ayer');
      expect(label(LocalDate(2026, 11, 29), first), '29 de noviembre');
    });

    test('on January 1, yesterday is December 31 of the year before', () {
      expect(label(LocalDate(2026, 12, 31), LocalDate(2027, 1, 1)), 'Ayer');
    });

    test('a day after today is never "Hoy" or "Ayer"', () {
      expect(label(LocalDate(2026, 11, 5)), '5 de noviembre');
    });
  });

  group('movementRowText', () {
    test('with a note: the note, then the category', () {
      final text = movementRowText(
        transaction(note: 'Mercado de la semana'),
        _category('Mercado', EntryKind.expense),
        _l10n,
      );
      expect(text, (title: 'Mercado de la semana', subtitle: 'Mercado'));
    });

    test('without a note: the category, then the kind', () {
      expect(
        movementRowText(
          transaction(),
          _category('Mercado', EntryKind.expense),
          _l10n,
        ),
        (title: 'Mercado', subtitle: 'Gasto'),
      );
      expect(
        movementRowText(
          transaction(kind: EntryKind.income),
          _category('Salario', EntryKind.income),
          _l10n,
        ),
        (title: 'Salario', subtitle: 'Ingreso'),
      );
    });

    test('a missing category reads "Sin categoría"', () {
      expect(movementRowText(transaction(), null, _l10n), (
        title: 'Sin categoría',
        subtitle: 'Gasto',
      ));
    });
  });
}
