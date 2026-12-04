import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

const _money = MoneyFormat();
final _today = LocalDate(2026, 11, 4);

/// Answers month summaries from a map; every other call fails the test.
final class _FakeTransactions implements TransactionRepository {
  _FakeTransactions(this.summaries, {this.error});

  final Map<YearMonth, MonthSummary> summaries;
  final Object? error;
  final List<YearMonth> requested = [];

  @override
  Stream<MonthSummary> watchMonthSummary(YearMonth month) {
    requested.add(month);
    if (error != null) return Stream.error(error!);
    return Stream.value(summaries[month] ?? MonthSummary.empty);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A month that ends with [available] pesos and has transactions.
MonthSummary _closing(int available) => available >= 0
    ? MonthSummary(
        income: Money(available + 500000),
        expenses: const Money(500000),
      )
    : MonthSummary(
        income: const Money(500000),
        expenses: Money(500000 - available),
      );

final class _Harness {
  _Harness(this.transactions);

  final _FakeTransactions transactions;
  final List<String> openedRoutes = [];
}

Future<_Harness> _pump(
  WidgetTester tester, {
  MonthSummary? current,
  MonthSummary? previous,
  LocalDate? today,
  bool hasMovements = true,
  bool hasUpcoming = false,
  Object? error,
  Size size = const Size(390, 1400),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final day = today ?? _today;
  final month = day.yearMonth;
  final harness = _Harness(
    _FakeTransactions({
      month: ?current,
      month.previous: ?previous,
    }, error: error),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HomeScreen(
        overview: WatchMonthOverview(harness.transactions),
        today: () => day,
        onOpenRoute: harness.openedRoutes.add,
        upcomingPayments: (header) => hasUpcoming
            ? Column(
                children: [
                  header(),
                  const SizedBox(
                    key: Key('upcoming'),
                    height: 120,
                    child: Text('upcoming payments'),
                  ),
                ],
              )
            : const SizedBox.shrink(),
        latestMovements: (header) => Column(
          children: [
            header(hasMovements: hasMovements),
            const Text('latest movements'),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

MonniSummaryCard _card(WidgetTester tester) =>
    tester.widget<MonniSummaryCard>(find.byType(MonniSummaryCard));

void main() {
  testWidgets('up: 2.265.000 → 2.455.600 is ↑ 8,4% vs. mes anterior', (
    tester,
  ) async {
    await _pump(
      tester,
      previous: const MonthSummary(
        income: Money(4000000),
        expenses: Money(1735000),
      ),
      current: const MonthSummary(
        income: Money(4000000),
        expenses: Money(1544400),
      ),
    );

    final card = _card(tester);
    expect(card.label, 'Disponible del mes');
    expect(card.amount, _money.format(const Money(2455600)));
    expect(card.tone, MonniSummaryTone.positive);
    expect(card.deltaLabel, '8,4%');
    expect(card.deltaDirection, MonniDeltaDirection.up);
    expect(card.deltaCaption, 'vs. mes anterior');
    expect(card.deltaSemanticLabel, 'Sube 8,4% frente al mes anterior');
  });

  testWidgets('down: 2.590.000 → 2.455.600 is ↓ 5,2%', (tester) async {
    await _pump(
      tester,
      previous: _closing(2590000),
      current: _closing(2455600),
    );

    final card = _card(tester);
    expect(card.deltaLabel, '5,2%');
    expect(card.deltaDirection, MonniDeltaDirection.down);
    expect(card.deltaSemanticLabel, 'Baja 5,2% frente al mes anterior');
  });

  testWidgets('no previous month: the caption alone, no pill', (tester) async {
    await _pump(tester, current: _closing(2455600));

    final card = _card(tester);
    expect(card.deltaLabel, isNull);
    expect(card.deltaCaption, 'Aún no hay un mes anterior para comparar');
    expect(find.byType(MonniDeltaPill), findsNothing);
  });

  testWidgets('a negative available is coral with a minus sign', (
    tester,
  ) async {
    await _pump(tester, previous: _closing(465000), current: _closing(-320000));

    final card = _card(tester);
    expect(card.amount, _money.formatSigned(const Money(-320000)));
    expect(card.tone, MonniSummaryTone.negative);
    expect(card.deltaLabel, '168,8%');
    expect(card.deltaDirection, MonniDeltaDirection.down);
  });

  testWidgets('a previous month at \$ 0 shows the difference in pesos', (
    tester,
  ) async {
    await _pump(tester, previous: _closing(0), current: _closing(150000));

    final card = _card(tester);
    expect(card.deltaLabel, _money.format(const Money(150000)));
    expect(card.deltaDirection, MonniDeltaDirection.up);
  });

  testWidgets('no change is a neutral "0%" pill', (tester) async {
    await _pump(
      tester,
      previous: _closing(1000000),
      current: _closing(1000000),
    );

    final card = _card(tester);
    expect(card.deltaLabel, '0%');
    expect(card.deltaDirection, MonniDeltaDirection.flat);
    expect(card.deltaSemanticLabel, 'Igual que el mes anterior');
  });

  testWidgets('the tiles show the month income and expenses', (tester) async {
    await _pump(
      tester,
      current: const MonthSummary(
        income: Money(3800000),
        expenses: Money(1344400),
      ),
    );

    final tiles = tester
        .widgetList<MonniStatTile>(find.byType(MonniStatTile))
        .map((t) => (t.label, t.value, t.tone))
        .toList();
    expect(tiles, [
      ('Ingresos', _money.format(const Money(3800000)), MonniStatTone.income),
      ('Gastos', _money.format(const Money(1344400)), MonniStatTone.expense),
    ]);
  });

  for (final pesos in [12345678, 999999999999]) {
    testWidgets('a long available ($pesos) is never cut', (tester) async {
      await _pump(tester, previous: _closing(1000), current: _closing(pesos));

      expect(tester.takeException(), isNull);
      expect(find.text(_money.format(Money(pesos))), findsOneWidget);
    });
  }

  testWidgets('"Ver todos" opens /transactions', (tester) async {
    final harness = await _pump(tester, current: _closing(1000));

    expect(find.text('Últimos movimientos'), findsOneWidget);
    await tester.tap(find.text('Ver todos'));

    expect(harness.openedRoutes, [transactionsRoute]);
    expect(transactionsRoute, '/transactions');
  });

  testWidgets('without movements there is no "Ver todos"', (tester) async {
    await _pump(tester, hasMovements: false);

    expect(find.text('Últimos movimientos'), findsOneWidget);
    expect(find.text('Ver todos'), findsNothing);
  });

  testWidgets('logo, no bell; without fixed payments the latest movements '
      'follow the tiles, with no gap left', (tester) async {
    await _pump(tester, current: _closing(1000));

    expect(
      tester.widget<MonniBrandMark>(find.byType(MonniBrandMark)).name,
      'monni',
    );
    expect(find.byType(IconButton), findsNothing);
    expect(find.textContaining('fijos'), findsNothing);
    final tiles = tester.getRect(find.byType(MonniStatTile).first);
    final title = tester.getRect(find.byType(MonniSectionTitle));
    expect(title.top - tiles.bottom, closeTo(28, 0.5));
  });

  testWidgets('«Próximos pagos fijos» sits between the tiles and the latest '
      'movements, 28 px from each', (tester) async {
    await _pump(tester, current: _closing(1000), hasUpcoming: true);

    final tiles = tester.getRect(find.byType(MonniStatTile).first);
    final titles = find.byType(MonniSectionTitle);
    expect(
      tester.widget<MonniSectionTitle>(titles.first).title,
      'Próximos pagos fijos',
    );
    expect(tester.getRect(titles.first).top - tiles.bottom, closeTo(28, 0.5));
    final upcoming = tester.getRect(find.byKey(const Key('upcoming')));
    expect(
      tester.widget<MonniSectionTitle>(titles.last).title,
      'Últimos movimientos',
    );
    expect(tester.getRect(titles.last).top - upcoming.bottom, closeTo(28, 0.5));
    expect(find.text('latest movements'), findsOneWidget);
  });

  testWidgets('"Ver todos" of the fixed payments opens /recurring', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      current: _closing(1000),
      hasUpcoming: true,
    );

    await tester.tap(find.text('Ver todos').first);

    expect(harness.openedRoutes, [recurringRoute]);
    expect(recurringRoute, '/recurring');
  });

  testWidgets('the month comes from the clock: Jan 1, 2027 compares with '
      'December 2026', (tester) async {
    final harness = await _pump(tester, today: LocalDate(2027, 1, 1));

    expect(harness.transactions.requested, [
      YearMonth(2027, 1),
      YearMonth(2026, 12),
    ]);
  });

  testWidgets('a failed read shows a message instead of the card', (
    tester,
  ) async {
    await _pump(tester, error: StateError('disk'));

    expect(find.text('No se pudo cargar el resumen.'), findsOneWidget);
    expect(find.byType(MonniSummaryCard), findsNothing);
  });

  testWidgets('a large font (200%) on a narrow phone does not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      size: const Size(320, 2400),
      previous: _closing(2265000),
      current: const MonthSummary(
        income: Money(12345678),
        expenses: Money(9876543),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
