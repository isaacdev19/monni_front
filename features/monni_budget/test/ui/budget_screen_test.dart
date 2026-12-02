import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

const _money = MoneyFormat();
final _nov = YearMonth(2026, 11);

String _plain(int pesos) => _money.format(Money(pesos));

final class _Harness {
  _Harness(this.categories, this.transactions, this.budgets);

  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  final DriftBudgetRepository budgets;
  final List<String> openedRoutes = [];
  final Map<String, Category> byName = {};

  /// Expense categories in the order of Figma 11:399, then Salud.
  Future<void> createCategories() async {
    for (final (name, icon) in [
      ('Alimentación', CategoryIcon.cart),
      ('Transporte', CategoryIcon.car),
      ('Ocio y salidas', CategoryIcon.coffee),
      ('Hogar', CategoryIcon.house),
      ('Educación', CategoryIcon.book),
      ('Salud', CategoryIcon.heart),
    ]) {
      byName[name] = await categories.create(
        name: name,
        kind: EntryKind.expense,
        icon: icon,
      );
    }
  }

  Future<void> limit(String name, int pesos, [YearMonth? month]) =>
      budgets.setLimit(month ?? _nov, byName[name]!.id, Money(pesos));

  Future<void> spend(String name, int pesos, [String date = '2026-11-10']) =>
      transactions.create(
        TransactionInput(
          kind: EntryKind.expense,
          amount: Money(pesos),
          categoryId: byName[name]!.id,
          date: LocalDate.parse(date),
        ),
      );

  /// Figma 11:399: 2.500.000 of limits, 1.709.000 spent.
  Future<void> figmaMonth() async {
    await limit('Alimentación', 650000);
    await limit('Transporte', 300000);
    await limit('Ocio y salidas', 350000);
    await limit('Hogar', 800000);
    await limit('Educación', 400000);
    await spend('Alimentación', 452000);
    await spend('Transporte', 272000);
    await spend('Ocio y salidas', 380000);
    await spend('Hogar', 485000);
    await spend('Educación', 120000);
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  Future<void> Function(_Harness harness)? seed,
  LocalDate Function()? today,
  Size size = const Size(390, 2200),
  WatchBudgetOverview Function(_Harness harness)? overview,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = openTestDatabase();
  final clock = steppingClock();
  final categories = DriftCategoryRepository(db, now: clock);
  final harness = _Harness(
    categories,
    DriftTransactionRepository(db, categories: categories, now: clock),
    DriftBudgetRepository(db, categories: categories, now: clock),
  );
  await tester.runAsync(() async {
    await harness.createCategories();
    await seed?.call(harness);
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BudgetScreen(
        overview:
            overview?.call(harness) ??
            watchBudgetOverviewFrom(
              budgets: harness.budgets,
              transactions: harness.transactions,
              categories: categories,
            ),
        categories: categories,
        onOpenRoute: harness.openedRoutes.add,
        today: today ?? () => LocalDate(2026, 11, 15),
      ),
    ),
  );
  await _settle(tester);
  return harness;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

MonniBudgetSummaryCard _card(WidgetTester tester) =>
    tester.widget<MonniBudgetSummaryCard>(find.byType(MonniBudgetSummaryCard));

List<(String, String?, MonniBudgetStatus, String)> _rows(WidgetTester tester) =>
    [
      for (final row in tester.widgetList<MonniBudgetRow>(
        find.byType(MonniBudgetRow),
      ))
        (row.name, row.percentLabel, row.status, row.limitLabel),
    ];

List<(MonniBudgetAlertLevel, String)> _alerts(WidgetTester tester) => [
  for (final alert in tester.widgetList<MonniBudgetAlert>(
    find.byType(MonniBudgetAlert),
  ))
    (alert.level, alert.message),
];

void main() {
  testWidgets('with data (Figma 11:399): header, card and rows', (
    tester,
  ) async {
    await _pump(tester, seed: (h) => h.figmaMonth());

    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('Presupuesto'), findsWidgets);
    final card = _card(tester);
    expect(card.available, _plain(791000));
    expect(card.availableTone, MonniSummaryTone.positive);
    expect(card.spent, _plain(1709000));
    expect(card.limit, _plain(2500000));
    expect(card.percentLabel, '68');
    expect(card.donutTone, MonniDonutTone.normal);
    expect(card.donutSemanticLabel, '68 % del presupuesto usado');
    expect(_rows(tester), [
      ('Alimentación', '69%', MonniBudgetStatus.normal, 'de ${_plain(650000)}'),
      (
        'Transporte',
        '90%',
        MonniBudgetStatus.nearLimit,
        'de ${_plain(300000)}',
      ),
      (
        'Ocio y salidas',
        'Excedido',
        MonniBudgetStatus.exceeded,
        'de ${_plain(350000)}',
      ),
      ('Hogar', '60%', MonniBudgetStatus.normal, 'de ${_plain(800000)}'),
      ('Educación', '30%', MonniBudgetStatus.normal, 'de ${_plain(400000)}'),
    ]);
    expect(find.byType(MonniNotice), findsNothing);
    expect(find.text('Por categoría'), findsOneWidget);
    expect(
      find.text('Los gastos sin tope no cuentan en el presupuesto.'),
      findsNothing,
    );
  });

  testWidgets('alerts: coral for the exceeded one first, then yellow', (
    tester,
  ) async {
    await _pump(tester, seed: (h) => h.figmaMonth());

    expect(_alerts(tester), [
      (
        MonniBudgetAlertLevel.exceeded,
        'Ocio y salidas superó su tope por ${_plain(30000)}',
      ),
      (MonniBudgetAlertLevel.near, 'Transporte va en 90% de su tope'),
    ]);
  });

  testWidgets('spending without a limit: a «sin tope» row and the note, not '
      'counted', (tester) async {
    await _pump(
      tester,
      seed: (h) async {
        await h.figmaMonth();
        await h.spend('Salud', 85000);
      },
    );

    expect(_rows(tester).last, (
      'Salud',
      null,
      MonniBudgetStatus.noLimit,
      'sin tope',
    ));
    expect(
      find.text('Los gastos sin tope no cuentan en el presupuesto.'),
      findsOneWidget,
    );
    expect(_card(tester).spent, _plain(1709000));
  });

  testWidgets('a negative available is coral and the donut passes 100 %', (
    tester,
  ) async {
    await _pump(
      tester,
      seed: (h) async {
        await h.limit('Alimentación', 1000000);
        await h.limit('Hogar', 1500000);
        await h.spend('Alimentación', 1500000);
        await h.spend('Hogar', 1300000);
      },
    );

    final card = _card(tester);
    expect(card.available, _money.formatSigned(const Money(-300000)));
    expect(card.availableTone, MonniSummaryTone.negative);
    expect(card.percentLabel, '112');
    expect(card.progress, closeTo(1.12, 0.0001));
    expect(card.donutTone, MonniDonutTone.over);
  });

  testWidgets('a new month copied: the notice and everything at 0 %; not '
      'again on the next open', (tester) async {
    Future<void> october(_Harness h) async {
      await h.limit('Alimentación', 650000, YearMonth(2026, 10));
      await h.limit('Hogar', 800000, YearMonth(2026, 10));
    }

    final harness = await _pump(tester, seed: october);

    final notice = tester.widget<MonniNotice>(find.byType(MonniNotice));
    expect(notice.title, 'Copiamos tu presupuesto de octubre');
    expect(
      notice.description,
      'Puedes ajustar los topes cuando quieras con Editar.',
    );
    expect(_card(tester).percentLabel, '0');
    expect(_rows(tester).map((r) => r.$2), ['0%', '0%']);
    expect(find.byType(MonniBudgetAlert), findsNothing);

    // Opening again: the month already has its limits.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        theme: MonniTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BudgetScreen(
          overview: watchBudgetOverviewFrom(
            budgets: harness.budgets,
            transactions: harness.transactions,
            categories: harness.categories,
          ),
          categories: harness.categories,
          onOpenRoute: (_) {},
          today: () => LocalDate(2026, 11, 15),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byType(MonniNotice), findsNothing);
    expect(_rows(tester), hasLength(2));
  });

  testWidgets('no budget: the empty state with «Crear presupuesto»', (
    tester,
  ) async {
    final harness = await _pump(tester);

    final empty = tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));
    expect(empty.title, 'Aún no tienes un presupuesto');
    expect(
      empty.description,
      'Define cuánto quieres gastar en cada categoría este mes y sigue tu '
      'avance.',
    );
    expect(empty.actionStyle, MonniEmptyStateAction.primary);
    expect(find.byType(MonniBudgetSummaryCard), findsNothing);
    expect(find.byType(MonniBudgetRow), findsNothing);

    await tester.tap(find.text('Crear presupuesto'));
    expect(harness.openedRoutes, [budgetEditRoute]);
  });

  testWidgets('«Editar» opens /budget/edit', (tester) async {
    final harness = await _pump(tester, seed: (h) => h.figmaMonth());

    await tester.tap(find.text('Editar'));

    expect(harness.openedRoutes, ['/budget/edit']);
  });

  testWidgets('a failed read shows a message', (tester) async {
    await _pump(
      tester,
      overview: (h) => WatchBudgetOverview(
        budgets: h.budgets,
        monthExpenses: (_) => Stream.error(StateError('disk')),
        categoryOrder: () => Stream.value(const []),
      ),
    );

    expect(find.text('No se pudo cargar el presupuesto.'), findsOneWidget);
    expect(find.byType(MonniBudgetSummaryCard), findsNothing);
  });

  testWidgets('back on December 1 it shows December and copies November', (
    tester,
  ) async {
    var today = LocalDate(2026, 11, 30);
    await _pump(
      tester,
      today: () => today,
      seed: (h) => h.limit('Alimentación', 650000),
    );
    expect(find.text('Noviembre 2026'), findsOneWidget);

    today = LocalDate(2026, 12, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(find.text('Diciembre 2026'), findsOneWidget);
    expect(
      tester.widget<MonniNotice>(find.byType(MonniNotice)).title,
      'Copiamos tu presupuesto de noviembre',
    );
  });

  testWidgets('an archived category with a limit keeps its name', (
    tester,
  ) async {
    await _pump(
      tester,
      seed: (h) async {
        await h.limit('Hogar', 800000);
        await h.spend('Hogar', 100000);
        await h.categories.archive(h.byName['Hogar']!.id);
      },
    );

    expect(_rows(tester).single.$1, 'Hogar');
  });

  testWidgets('long amounts fit without overflow', (tester) async {
    await _pump(
      tester,
      size: const Size(320, 2400),
      seed: (h) async {
        await h.limit('Alimentación', 999999999999);
        await h.limit('Ocio y salidas', 1);
        await h.spend('Alimentación', 123456789012);
        await h.spend('Ocio y salidas', 98765432);
        await h.spend('Salud', 55555555555);
      },
    );

    expect(tester.takeException(), isNull);
  });

  for (final (label, seed) in <(String, Future<void> Function(_Harness))>[
    ('with data', (h) => h.figmaMonth()),
    ('no budget', (_) async {}),
    (
      'just copied',
      (h) => h.limit('Alimentación', 650000, YearMonth(2026, 10)),
    ),
  ]) {
    testWidgets('a 200% font on a 320 px phone does not overflow ($label)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pump(tester, size: const Size(320, 4000), seed: seed);

      expect(tester.takeException(), isNull);
    });
  }
}
