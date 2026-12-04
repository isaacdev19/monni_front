import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _l10n = lookupAppLocalizations(const Locale('es'));
const _money = MoneyFormat();
const _colors = MonniColors.light;

/// Wednesday, November 4, 2026.
final _today = LocalDate(2026, 11, 4);

final class _Harness {
  _Harness(this.categories, this.transactions);

  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;

  /// Every write runs outside the fake clock: Drift needs real timers.
  Future<Category> category(WidgetTester tester, String name) async {
    final all = (await tester.runAsync(
      () async => [
        ...await categories.watchCategories(EntryKind.expense).first,
        ...await categories.watchCategories(EntryKind.income).first,
      ],
    ))!;
    return all.firstWhere((c) => c.name == name);
  }

  Future<Transaction> add(
    WidgetTester tester, {
    required String category,
    required int pesos,
    required int day,
    int month = 11,
    String? note,
  }) async {
    final found = await this.category(tester, category);
    return (await tester.runAsync(
      () => transactions.create(
        TransactionInput(
          kind: found.kind,
          amount: Money(pesos),
          categoryId: found.id,
          date: LocalDate(2026, month, day),
          note: note,
        ),
      ),
    ))!;
  }
}

/// Sets up the database, then [seed] adds rows before the screen shows.
Future<_Harness> _pump(
  WidgetTester tester, {
  Future<void> Function(_Harness harness)? seed,
  LocalDate? today,
  Size size = const Size(390, 1800),
  ValueChanged<String>? onOpenRoute,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = openTestDatabase();
  final categories = DriftCategoryRepository(db);
  await tester.runAsync(() => DefaultCategoriesSeeder(db).seedIfEmpty(_l10n));
  final harness = _Harness(
    categories,
    DriftTransactionRepository(
      db,
      categories: categories,
      now: steppingClock(),
    ),
  );
  await seed?.call(harness);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TransactionsScreen(
        transactions: harness.transactions,
        categories: categories,
        onOpenRoute: onOpenRoute,
        today: () => today ?? _today,
      ),
    ),
  );
  await _settle(tester);
  return harness;
}

/// Lets the Drift streams emit, then rebuilds.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

/// November: today (4th) +3.614.600, yesterday (3rd) −68.200 and the 2nd
/// at zero. Balance 3.800.000 + 89.900 − 185.400 − 68.200 − 89.900 = 3.546.400.
Future<void> _seedNovember(_Harness h, WidgetTester tester) async {
  await h.add(tester, category: 'Internet', pesos: 89900, day: 2);
  await h.add(tester, category: 'Otros', pesos: 89900, day: 2);
  await h.add(tester, category: 'Salud', pesos: 68200, day: 3);
  await h.add(tester, category: 'Salario', pesos: 3800000, day: 4);
  await h.add(
    tester,
    category: 'Mercado',
    pesos: 185400,
    day: 4,
    note: 'Mercado de la semana',
  );
}

List<(String, String, MonniDayTotalTone)> _dayHeaders(WidgetTester tester) => [
  for (final h in tester.widgetList<MonniDayHeader>(
    find.byType(MonniDayHeader),
  ))
    (h.label, h.total, h.tone),
];

MonniPageHeader _pageHeader(WidgetTester tester) =>
    tester.widget<MonniPageHeader>(find.byType(MonniPageHeader));

MonniFilterChip _chip(WidgetTester tester, String label) =>
    tester.widget<MonniFilterChip>(find.widgetWithText(MonniFilterChip, label));

Future<void> _tapChip(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(MonniFilterChip, label));
  await _settle(tester);
}

String _signed(int pesos) => _money.formatSigned(Money(pesos));

void main() {
  testWidgets('header: month, title and the balance in green', (tester) async {
    await _pump(tester, seed: (h) => _seedNovember(h, tester));

    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('Movimientos'), findsOneWidget);
    final header = _pageHeader(tester);
    expect(header.trailingLabel, 'Balance del mes');
    expect(header.trailingValue, _money.format(const Money(3546400)));
    expect(header.trailingTone, MonniValueTone.positive);
  });

  testWidgets('groups by day, newest first, with the three total states', (
    tester,
  ) async {
    await _pump(tester, seed: (h) => _seedNovember(h, tester));

    expect(_dayHeaders(tester), [
      ('Hoy', _signed(3614600), MonniDayTotalTone.positive),
      ('Ayer', _signed(-68200), MonniDayTotalTone.negative),
      (
        '2 de noviembre',
        r'$'
            ' '
            '0',
        MonniDayTotalTone.zero,
      ),
    ]);
    expect(find.byType(MonniListCard), findsNWidgets(3));
    // The day-total colors come from the design system tones.
    final zero = tester.widget<Text>(
      find.text(
        r'$'
        ' '
        '0',
      ),
    );
    expect(zero.style!.color, _colors.text.secondary);
  });

  testWidgets('rows: the note with its category, or the category with the '
      'kind; amounts signed', (tester) async {
    await _pump(tester, seed: (h) => _seedNovember(h, tester));

    final rows = [
      for (final r in tester.widgetList<MonniMovementRow>(
        find.byType(MonniMovementRow),
      ))
        (r.title, r.subtitle, r.amount, r.amountTone),
    ];
    expect(rows, [
      (
        'Mercado de la semana',
        'Mercado',
        _signed(-185400),
        MonniAmountTone.expense,
      ),
      ('Salario', 'Ingreso', _signed(3800000), MonniAmountTone.income),
      ('Salud', 'Gasto', _signed(-68200), MonniAmountTone.expense),
      ('Otros', 'Ingreso', _signed(89900), MonniAmountTone.income),
      ('Internet', 'Gasto', _signed(-89900), MonniAmountTone.expense),
    ]);
    final hint = tester.widget<MonniInlineHint>(find.byType(MonniInlineHint));
    expect(
      (hint.before, hint.highlight, hint.after),
      ('Usa el botón ', 'Registrar', ' para agregar un movimiento.'),
    );
  });

  testWidgets('Gastos keeps expenses, nets only them and leaves the balance', (
    tester,
  ) async {
    await _pump(tester, seed: (h) => _seedNovember(h, tester));
    final balance = _pageHeader(tester).trailingValue;

    await _tapChip(tester, 'Gastos');

    expect(_chip(tester, 'Gastos').selected, isTrue);
    expect(_chip(tester, 'Todos').selected, isFalse);
    expect(_dayHeaders(tester), [
      ('Hoy', _signed(-185400), MonniDayTotalTone.negative),
      ('Ayer', _signed(-68200), MonniDayTotalTone.negative),
      ('2 de noviembre', _signed(-89900), MonniDayTotalTone.negative),
    ]);
    expect(_pageHeader(tester).trailingValue, balance);
  });

  testWidgets('Ingresos keeps incomes and nets only them', (tester) async {
    await _pump(tester, seed: (h) => _seedNovember(h, tester));

    await _tapChip(tester, 'Ingresos');

    expect(_chip(tester, 'Ingresos').tone, MonniFilterChipTone.income);
    expect(_dayHeaders(tester), [
      ('Hoy', _signed(3800000), MonniDayTotalTone.positive),
      ('2 de noviembre', _signed(89900), MonniDayTotalTone.positive),
    ]);
  });

  testWidgets('Ingresos with no incomes: empty state, no footer; Ver todos '
      'goes back to Todos', (tester) async {
    await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Mercado', pesos: 52700, day: 4),
    );

    await _tapChip(tester, 'Ingresos');

    final empty = tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));
    expect(empty.title, 'No hay ingresos en noviembre');
    expect(empty.description, 'Este mes todavía no registras ingresos.');
    expect(empty.actionLabel, 'Ver todos');
    expect(find.byType(MonniDayHeader), findsNothing);
    expect(find.byType(MonniInlineHint), findsNothing);
    expect(_pageHeader(tester).trailingTone, MonniValueTone.negative);

    await tester.tap(find.text('Ver todos'));
    await _settle(tester);

    expect(_chip(tester, 'Todos').selected, isTrue);
    expect(find.byType(MonniEmptyState), findsNothing);
    expect(find.byType(MonniDayHeader), findsOneWidget);
  });

  testWidgets('Gastos with no expenses: its own empty state', (tester) async {
    await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Salario', pesos: 100000, day: 4),
    );

    await _tapChip(tester, 'Gastos');

    final empty = tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));
    expect(empty.title, 'No hay gastos en noviembre');
    expect(empty.description, 'Este mes todavía no registras gastos.');
    expect(empty.onAction, isNotNull);
  });

  testWidgets('a month with no movements: empty state without action, gray '
      r'"$ 0" balance and no footer', (tester) async {
    // Another month's movement does not count.
    await _pump(
      tester,
      seed: (h) =>
          h.add(tester, category: 'Mercado', pesos: 1000, day: 31, month: 10),
    );

    final empty = tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));
    expect(empty.title, 'Aún no hay movimientos');
    expect(
      empty.description,
      'Usa el botón Registrar para agregar el primero.',
    );
    expect(find.text('Ver todos'), findsNothing);
    expect(find.byType(MonniInlineHint), findsNothing);
    final header = _pageHeader(tester);
    expect(
      header.trailingValue,
      r'$'
      ' '
      '0',
    );
    expect(header.trailingTone, MonniValueTone.zero);

    // Filtering an empty month still says the month is empty.
    await _tapChip(tester, 'Gastos');
    expect(
      tester.widget<MonniEmptyState>(find.byType(MonniEmptyState)).title,
      'Aún no hay movimientos',
    );
  });

  testWidgets('a negative balance is red with a minus sign', (tester) async {
    await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Mercado', pesos: 245600, day: 4),
    );

    final header = _pageHeader(tester);
    expect(header.trailingValue, _signed(-245600));
    expect(header.trailingTone, MonniValueTone.negative);
  });

  testWidgets('a new movement shows up without reopening the screen', (
    tester,
  ) async {
    final harness = await _pump(tester);
    expect(find.byType(MonniEmptyState), findsOneWidget);

    await harness.add(tester, category: 'Comida', pesos: 18200, day: 3);
    await _settle(tester);

    expect(_dayHeaders(tester), [
      ('Ayer', _signed(-18200), MonniDayTotalTone.negative),
    ]);
    expect(_pageHeader(tester).trailingValue, _signed(-18200));
  });

  testWidgets('an archived category still names its movements', (tester) async {
    final harness = await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Hogar', pesos: 50000, day: 4),
    );
    final home = await harness.category(tester, 'Hogar');

    await tester.runAsync(() => harness.categories.archive(home.id));
    await _settle(tester);

    expect(
      tester.widget<MonniMovementRow>(find.byType(MonniMovementRow)).title,
      'Hogar',
    );
  });

  testWidgets('tapping a row opens its edit route', (tester) async {
    final opened = <String>[];
    late Transaction market;
    await _pump(
      tester,
      seed: (h) async => market = await h.add(
        tester,
        category: 'Mercado',
        pesos: 1000,
        day: 4,
      ),
      onOpenRoute: opened.add,
    );

    await tester.tap(find.byType(MonniMovementRow));
    await tester.pumpAndSettle();

    expect(opened, ['/transactions/${market.id}/edit']);
  });

  testWidgets('without onOpenRoute a row does not react', (tester) async {
    await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Mercado', pesos: 1000, day: 4),
    );

    expect(
      tester.widget<MonniMovementRow>(find.byType(MonniMovementRow)).onTap,
      isNull,
    );
  });

  testWidgets('the 1st of the month: "Hoy" is the 1st and yesterday belongs '
      'to the previous month', (tester) async {
    await _pump(
      tester,
      today: LocalDate(2026, 11, 1),
      seed: (h) async {
        await h.add(tester, category: 'Mercado', pesos: 1000, day: 1);
        await h.add(
          tester,
          category: 'Mercado',
          pesos: 2000,
          day: 31,
          month: 10,
        );
      },
    );

    expect(_dayHeaders(tester).map((h) => h.$1), ['Hoy']);
  });

  testWidgets('a long note and a long amount fit without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      size: const Size(320, 1400),
      seed: (h) => h.add(
        tester,
        category: 'Otros gastos',
        pesos: 999999999999,
        day: 4,
        note: 'Una nota muy larga ' * 7,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text(_signed(-999999999999)), findsWidgets);
  });

  testWidgets('a large font (200%) on a narrow phone does not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      size: const Size(320, 3000),
      seed: (h) => _seedNovember(h, tester),
    );

    expect(tester.takeException(), isNull);
    // The chips wrap instead of overflowing: Ingresos goes below Todos.
    final todos = tester.getRect(find.widgetWithText(MonniFilterChip, 'Todos'));
    final incomes = tester.getRect(
      find.widgetWithText(MonniFilterChip, 'Ingresos'),
    );
    expect(incomes.top, greaterThan(todos.top));
  });
}
