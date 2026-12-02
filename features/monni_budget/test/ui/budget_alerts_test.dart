import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

/// Budget alerts on the real screen, at the edges of 85 % and 100 %.
const _money = MoneyFormat();
final _nov = YearMonth(2026, 11);

final class _Harness {
  _Harness(this.categories, this.transactions, this.budgets);

  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  final DriftBudgetRepository budgets;
  final Map<String, Category> byName = {};

  Future<void> limit(String name, int pesos) =>
      budgets.setLimit(_nov, byName[name]!.id, Money(pesos));

  Future<void> spend(String name, int pesos) => transactions.create(
    TransactionInput(
      kind: EntryKind.expense,
      amount: Money(pesos),
      categoryId: byName[name]!.id,
      date: LocalDate(2026, 11, 10),
    ),
  );
}

const _names = ['Mercado', 'Comida', 'Transporte', 'Hogar', 'Ocio', 'Salud'];

Future<_Harness> _pump(
  WidgetTester tester,
  Future<void> Function(_Harness harness) seed, {
  Size size = const Size(390, 2400),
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
    for (final name in _names) {
      harness.byName[name] = await categories.create(
        name: name,
        kind: EntryKind.expense,
        icon: CategoryIcon.cart,
      );
    }
    await seed(harness);
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BudgetScreen(
        overview: watchBudgetOverviewFrom(
          budgets: harness.budgets,
          transactions: harness.transactions,
          categories: categories,
        ),
        categories: categories,
        onOpenRoute: (_) {},
        today: () => LocalDate(2026, 11, 15),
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

List<(MonniBudgetAlertLevel, String)> _alerts(WidgetTester tester) => [
  for (final alert in tester.widgetList<MonniBudgetAlert>(
    find.byType(MonniBudgetAlert),
  ))
    (alert.level, alert.message),
];

/// Mercado with a limit of 650.000 and [spent] this month.
Future<void> Function(_Harness) _mercado(int spent) => (h) async {
  await h.limit('Mercado', 650000);
  if (spent > 0) await h.spend('Mercado', spent);
};

void main() {
  testWidgets('84,9 %: no alert and no gap before «Por categoría»', (
    tester,
  ) async {
    await _pump(tester, _mercado(551850));

    expect(find.byType(MonniBudgetAlert), findsNothing);
    final card = tester.getRect(find.byType(MonniBudgetSummaryCard));
    final title = tester.getRect(find.byType(MonniSectionTitle));
    expect(title.top - card.bottom, closeTo(27, 0.5));
  });

  testWidgets('exactly 85 %: yellow, «va en 85% de su tope»', (tester) async {
    await _pump(tester, _mercado(552500));

    expect(_alerts(tester), [
      (MonniBudgetAlertLevel.near, 'Mercado va en 85% de su tope'),
    ]);
  });

  testWidgets('exactly 100 %: yellow, «llegó a su tope»', (tester) async {
    await _pump(tester, _mercado(650000));

    expect(_alerts(tester), [
      (MonniBudgetAlertLevel.near, 'Mercado llegó a su tope'),
    ]);
  });

  testWidgets('100,1 %: coral with the exact amount over', (tester) async {
    await _pump(tester, _mercado(650650));

    expect(_alerts(tester), [
      (
        MonniBudgetAlertLevel.exceeded,
        'Mercado superó su tope por ${_money.format(const Money(650))}',
      ),
    ]);
  });

  testWidgets('one peso over: coral, «por \$ 1»', (tester) async {
    await _pump(tester, _mercado(650001));

    expect(
      _alerts(tester).single.$2,
      'Mercado superó su tope por ${_money.format(const Money(1))}',
    );
  });

  testWidgets('nothing spent: no alert', (tester) async {
    await _pump(tester, _mercado(0));

    expect(find.byType(MonniBudgetAlert), findsNothing);
  });

  testWidgets('a 1-peso limit: yellow at 1, coral by \$ 1 at 2', (
    tester,
  ) async {
    await _pump(tester, (h) async {
      await h.limit('Mercado', 1);
      await h.spend('Mercado', 1);
      await h.limit('Comida', 1);
      await h.spend('Comida', 2);
    });

    expect(_alerts(tester), [
      (
        MonniBudgetAlertLevel.exceeded,
        'Comida superó su tope por ${_money.format(const Money(1))}',
      ),
      (MonniBudgetAlertLevel.near, 'Mercado llegó a su tope'),
    ]);
  });

  testWidgets('several at once: all of them, exceeded first, each by its '
      'share used', (tester) async {
    await _pump(tester, (h) async {
      // Exceeded: Ocio 200 %, Comida 150 %, Mercado 110 %.
      await h.limit('Mercado', 100000);
      await h.spend('Mercado', 110000);
      await h.limit('Comida', 100000);
      await h.spend('Comida', 150000);
      await h.limit('Ocio', 50000);
      await h.spend('Ocio', 100000);
      // Near: Hogar 95 %, Transporte 86 %.
      await h.limit('Transporte', 100000);
      await h.spend('Transporte', 86000);
      await h.limit('Hogar', 100000);
      await h.spend('Hogar', 95000);
      // Normal: no alert.
      await h.limit('Salud', 100000);
      await h.spend('Salud', 10000);
    });

    expect(_alerts(tester), [
      (
        MonniBudgetAlertLevel.exceeded,
        'Ocio superó su tope por ${_money.format(const Money(50000))}',
      ),
      (
        MonniBudgetAlertLevel.exceeded,
        'Comida superó su tope por ${_money.format(const Money(50000))}',
      ),
      (
        MonniBudgetAlertLevel.exceeded,
        'Mercado superó su tope por ${_money.format(const Money(10000))}',
      ),
      (MonniBudgetAlertLevel.near, 'Hogar va en 95% de su tope'),
      (MonniBudgetAlertLevel.near, 'Transporte va en 86% de su tope'),
    ]);
  });

  testWidgets('screen readers hear a prefix on each alert', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, (h) async {
      await h.limit('Mercado', 100000);
      await h.spend('Mercado', 90000);
      await h.limit('Comida', 100000);
      await h.spend('Comida', 130000);
    });

    expect(
      find.bySemanticsLabel('Alerta: Mercado va en 90% de su tope'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Tope superado: Comida superó su tope por '
        '${_money.format(const Money(30000))}',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a new expense raises the alert without reopening', (
    tester,
  ) async {
    final harness = await _pump(tester, _mercado(500000));
    expect(find.byType(MonniBudgetAlert), findsNothing);

    await tester.runAsync(() => harness.spend('Mercado', 60000));
    await _settle(tester);

    expect(_alerts(tester), [
      (MonniBudgetAlertLevel.near, 'Mercado va en 86% de su tope'),
    ]);
  });

  testWidgets('five alerts at a 200% font on a 320 px phone fit', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, size: const Size(320, 5000), (h) async {
      for (final name in ['Mercado', 'Comida', 'Transporte', 'Hogar', 'Ocio']) {
        await h.limit(name, 100000);
        await h.spend(name, 123456789);
      }
    });

    expect(tester.takeException(), isNull);
    expect(find.byType(MonniBudgetAlert), findsNWidgets(5));
  });
}
