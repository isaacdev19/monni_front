import 'package:app/main.dart';
import 'package:app/src/bootstrap.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/first_use/first_use_providers.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/fake_first_use_repository.dart';

/// End to end: Registrar → Movimientos → Inicio on the real app, router and
/// an in-memory database, with the clock fixed on Wednesday, November 4,
/// 2026.
final _l10n = lookupAppLocalizations(const Locale('es'));
const _money = MoneyFormat();
final _today = LocalDate(2026, 11, 4);

String _plain(int pesos) => _money.format(Money(pesos));
String _signed(int pesos) => _money.formatSigned(Money(pesos));

final class _App {
  _App(this.tester, this.container);

  final WidgetTester tester;
  final ProviderContainer container;

  TransactionRepository get _transactions =>
      container.read(transactionRepositoryProvider);

  /// Lets the Drift streams emit, then rebuilds.
  Future<void> settle() async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> openTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(MonniBottomNav),
        matching: find.text(label),
      ),
    );
    await settle();
  }

  Future<void> openHome() => openTab(_l10n.shellNavHome);

  Future<void> openMovements() => openTab(_l10n.shellNavTransactions);

  /// Fills Registrar through the UI and saves; back on the tab it came from.
  Future<void> register(EntryKind kind, int pesos, String category) async {
    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();
    if (kind == EntryKind.income) {
      await tester.tap(find.text(_l10n.transactionsNewKindIncome));
      await tester.pumpAndSettle();
    }
    await tester.enterText(
      find.descendant(
        of: find.byType(MonniAmountInput),
        matching: find.byType(TextField),
      ),
      '$pesos',
    );
    await tester.tap(find.widgetWithText(MonniCategoryOption, category));
    await tester.pump();
    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.pumpAndSettle();
    await settle();
  }

  /// Writes through the repository: for other months (Registrar would need
  /// the date picker) and for deleting (there is no delete UI yet).
  Future<Transaction> seed(
    EntryKind kind,
    int pesos,
    LocalDate date, {
    String? category,
  }) async {
    final saved = (await tester.runAsync(() async {
      final categories = await container
          .read(categoryRepositoryProvider)
          .watchCategories(kind)
          .first;
      final chosen = category == null
          ? categories.first
          : categories.firstWhere((c) => c.name == category);
      return _transactions.create(
        TransactionInput(
          kind: kind,
          amount: Money(pesos),
          categoryId: chosen.id,
          date: date,
        ),
      );
    }))!;
    await settle();
    return saved;
  }

  Future<void> delete(String id) async {
    await tester.runAsync(() => _transactions.delete(id));
    await settle();
  }

  /// Every transaction saved, deleted ones excluded, newest first.
  Future<List<Transaction>> latest() async => (await tester.runAsync(
    () => _transactions.watchLatest(limit: 50).first,
  ))!;

  // What Inicio shows.
  MonniSummaryCard get card =>
      tester.widget<MonniSummaryCard>(find.byType(MonniSummaryCard));

  List<String> get tiles => [
    for (final t in tester.widgetList<MonniStatTile>(
      find.byType(MonniStatTile),
    ))
      t.value,
  ];

  // What Movimientos shows.
  List<(String, String, MonniDayTotalTone)> get days => [
    for (final h in tester.widgetList<MonniDayHeader>(
      find.byType(MonniDayHeader),
    ))
      (h.label, h.total, h.tone),
  ];

  MonniPageHeader get pageHeader =>
      tester.widget<MonniPageHeader>(find.byType(MonniPageHeader));

  // Both.
  List<(String, String, String)> get rows => [
    for (final r in tester.widgetList<MonniMovementRow>(
      find.byType(MonniMovementRow),
    ))
      (r.title, r.subtitle, r.amount),
  ];

  MonniEmptyState get emptyState =>
      tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));

  void expectNoErrors() => expect(tester.takeException(), isNull);
}

Future<_App> _start(
  WidgetTester tester, {
  Size size = const Size(390, 1600),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  var now = DateTime.utc(2026, 11, 4, 15);
  final container = (await tester.runAsync(
    () => bootstrap(
      overrides: [
        firstUseRepositoryProvider.overrideWithValue(FakeFirstUseRepository()),
        databaseExecutorProvider.overrideWithValue(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        ),
        todayProvider.overrideWithValue(() => _today),
        // One second per read: rows saved the same day keep their order.
        nowProvider.overrideWithValue(
          () => now = now.add(const Duration(seconds: 1)),
        ),
      ],
    ),
  ))!;
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MonniApp()),
  );
  final app = _App(tester, container);
  await app.settle();
  expect(find.byType(HomeScreen), findsOneWidget);
  return app;
}

void main() {
  testWidgets('1. no data: Inicio and Movimientos are empty', (tester) async {
    final app = await _start(tester);

    expect(app.card.amount, _plain(0));
    expect(app.card.deltaLabel, isNull);
    expect(app.card.deltaCaption, _l10n.homeNoPreviousMonth);
    expect(app.tiles, [_plain(0), _plain(0)]);
    expect(app.emptyState.title, _l10n.transactionsLatestEmptyTitle);
    expect(find.text(_l10n.homeSeeAll), findsNothing);

    await app.openMovements();
    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(app.pageHeader.trailingValue, _plain(0));
    expect(app.pageHeader.trailingTone, MonniValueTone.zero);
    expect(app.emptyState.title, _l10n.transactionsEmptyMonthTitle);
    expect(find.byType(MonniInlineHint), findsNothing);
    app.expectNoErrors();
  });

  testWidgets('2. an expense shows on Movimientos and lowers Inicio', (
    tester,
  ) async {
    final app = await _start(tester);

    await app.register(EntryKind.expense, 185400, 'Mercado');

    // Saving returns to Inicio, where "+" was pressed.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(app.card.amount, _signed(-185400));
    expect(app.card.tone, MonniSummaryTone.negative);
    expect(app.tiles, [_plain(0), _plain(185400)]);
    expect(app.rows, [('Mercado', 'Gasto · Hoy', _signed(-185400))]);
    expect(find.text(_l10n.homeSeeAll), findsOneWidget);

    await app.openMovements();
    expect(app.days, [('Hoy', _signed(-185400), MonniDayTotalTone.negative)]);
    expect(app.rows, [('Mercado', 'Gasto', _signed(-185400))]);
    expect(app.pageHeader.trailingValue, _signed(-185400));
    app.expectNoErrors();
  });

  testWidgets('3. an income raises Ingresos and the available', (tester) async {
    final app = await _start(tester);
    await app.register(EntryKind.expense, 185400, 'Mercado');

    await app.register(EntryKind.income, 3800000, 'Salario');

    expect(app.tiles, [_plain(3800000), _plain(185400)]);
    expect(app.card.amount, _plain(3614600));
    expect(app.card.tone, MonniSummaryTone.positive);

    await app.openMovements();
    expect(app.days, [('Hoy', _signed(3614600), MonniDayTotalTone.positive)]);
    expect(app.rows.first.$1, 'Salario');
    app.expectNoErrors();
  });

  testWidgets(r'4. an expense and an income of the same amount: "$ 0"', (
    tester,
  ) async {
    final app = await _start(tester);

    await app.register(EntryKind.expense, 89900, 'Mercado');
    await app.register(EntryKind.income, 89900, 'Otros');

    expect(app.card.amount, _plain(0));
    await app.openMovements();
    expect(app.days, [('Hoy', _plain(0), MonniDayTotalTone.zero)]);
    app.expectNoErrors();
  });

  testWidgets('5a. the Ingresos filter with only expenses: empty, then "Ver '
      'todos" back to Todos', (tester) async {
    final app = await _start(tester);
    await app.register(EntryKind.expense, 52700, 'Comida');
    await app.openMovements();
    final balance = app.pageHeader.trailingValue;

    await tester.tap(find.text(_l10n.transactionsFilterIncomes));
    await app.settle();

    expect(app.emptyState.title, 'No hay ingresos en noviembre');
    expect(app.pageHeader.trailingValue, balance);
    await tester.tap(find.text(_l10n.transactionsEmptyShowAll));
    await app.settle();
    expect(find.byType(MonniEmptyState), findsNothing);
    expect(app.days, hasLength(1));
    app.expectNoErrors();
  });

  testWidgets('5b. the Gastos filter with only incomes: its own empty state', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.register(EntryKind.income, 100000, 'Salario');
    await app.openMovements();

    await tester.tap(find.text(_l10n.transactionsFilterExpenses));
    await app.settle();

    expect(app.emptyState.title, 'No hay gastos en noviembre');
    await tester.tap(find.text(_l10n.transactionsEmptyShowAll));
    await app.settle();
    expect(app.rows.single.$1, 'Salario');
  });

  testWidgets('6. a negative available: expenses above income', (tester) async {
    final app = await _start(tester);

    await app.register(EntryKind.income, 100000, 'Salario');
    await app.register(EntryKind.expense, 245600, 'Hogar');

    expect(app.card.amount, _signed(-145600));
    expect(app.card.tone, MonniSummaryTone.negative);
    await app.openMovements();
    expect(app.pageHeader.trailingValue, _signed(-145600));
    expect(app.pageHeader.trailingTone, MonniValueTone.negative);
  });

  testWidgets('7. a previous month with data: the change goes up', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.seed(EntryKind.income, 2265000, LocalDate(2026, 10, 15));

    await app.register(EntryKind.income, 2455600, 'Salario');

    expect(app.card.deltaLabel, '8,4%');
    expect(app.card.deltaDirection, MonniDeltaDirection.up);
    expect(app.card.deltaCaption, _l10n.homeChangeCaption);
  });

  testWidgets('8. a previous month with data: the change goes down', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.seed(EntryKind.income, 2590000, LocalDate(2026, 10, 15));

    await app.register(EntryKind.income, 2455600, 'Salario');

    expect(app.card.deltaLabel, '5,2%');
    expect(app.card.deltaDirection, MonniDeltaDirection.down);
  });

  testWidgets('9. a soft-deleted movement counts nowhere', (tester) async {
    final app = await _start(tester);
    await app.register(EntryKind.income, 1000000, 'Salario');
    await app.register(EntryKind.expense, 50000, 'Mercado');
    final expense = (await app.latest()).firstWhere(
      (t) => t.kind == EntryKind.expense,
    );
    // October has only a deleted movement: still no previous month.
    final october = await app.seed(
      EntryKind.income,
      700000,
      LocalDate(2026, 10, 10),
    );
    await app.delete(october.id);

    await app.delete(expense.id);

    expect(app.card.amount, _plain(1000000));
    expect(app.card.deltaCaption, _l10n.homeNoPreviousMonth);
    expect(app.tiles, [_plain(1000000), _plain(0)]);
    expect(app.rows.map((r) => r.$1), ['Salario']);
    await app.openMovements();
    expect(app.days, [('Hoy', _signed(1000000), MonniDayTotalTone.positive)]);
    expect(app.rows.map((r) => r.$1), ['Salario']);
    expect(app.pageHeader.trailingValue, _plain(1000000));
  });

  testWidgets('10. another month stays out of Movimientos but shows in the '
      'latest movements', (tester) async {
    final app = await _start(tester);

    await app.seed(
      EntryKind.expense,
      30000,
      LocalDate(2026, 10, 31),
      category: 'Comida',
    );

    expect(app.rows, [('Comida', 'Gasto · 31 de octubre', _signed(-30000))]);
    await app.openMovements();
    expect(app.emptyState.title, _l10n.transactionsEmptyMonthTitle);
    expect(find.byType(MonniDayHeader), findsNothing);
  });

  testWidgets('"Ver todos" on Inicio opens Movimientos with the same data', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.register(EntryKind.expense, 18200, 'Comida');

    await tester.tap(find.text(_l10n.homeSeeAll));
    await app.settle();

    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(app.rows, [('Comida', 'Gasto', _signed(-18200))]);
  });

  testWidgets('3 at a 200% font on a 320 px phone: no overflow anywhere', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await _start(tester, size: const Size(320, 3000));

    await app.register(EntryKind.expense, 185400, 'Mercado');
    await app.register(EntryKind.income, 3800000, 'Salario');
    app.expectNoErrors();

    await app.openMovements();
    app.expectNoErrors();
    expect(app.days, hasLength(1));
  });
}
