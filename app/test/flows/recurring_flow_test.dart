import 'package:app/main.dart';
import 'package:app/src/bootstrap.dart';
import 'package:app/src/budget/budget_providers.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/first_use/first_use_providers.dart';
import 'package:app/src/recurring/recurring_providers.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart' as tx;

import '../support/fake_first_use_repository.dart';

/// End to end: Gastos fijos → Confirmar pago → Pagados → Movimientos →
/// Presupuesto → Inicio, on the real app, router and an in-memory database.
///
/// The clock starts on Wednesday, November 4, 2026. [_App.travelTo] moves
/// it and sends the app to the background and back, as when the phone
/// opens the app on another day: every screen reads the clock again.
final _l10n = lookupAppLocalizations(const Locale('es'));
const _money = MoneyFormat();
final _nov4 = LocalDate(2026, 11, 4);

String _pesos(int pesos) => _money.format(Money(pesos));
String _signed(int pesos) => _money.formatSigned(Money(pesos));
DateTime _day(int year, int month, int day) => DateTime(year, month, day);

final class _App {
  _App(this.tester, this.container);

  final WidgetTester tester;
  final ProviderContainer container;

  /// What `todayProvider` answers.
  LocalDate today = _nov4;

  RecurringRepository get _items => container.read(recurringRepositoryProvider);

  /// Lets the Drift streams emit, then rebuilds.
  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  // Navigation.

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
  Future<void> openRecurring() => openTab(_l10n.shellNavRecurring);
  Future<void> openMovements() => openTab(_l10n.shellNavTransactions);
  Future<void> openBudget() => openTab(_l10n.shellNavBudget);

  /// The Pendientes or Pagados tab of Gastos fijos.
  Future<void> openPaidTab() => _tapTab(_l10n.recurringTabPaid);
  Future<void> openPendingTab() => _tapTab(_l10n.recurringTabPending);

  Future<void> _tapTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(MonniCountTabs),
        matching: find.text(label),
      ),
    );
    await settle();
  }

  String get location {
    final context = tester.element(find.byType(Navigator).first);
    return GoRouter.of(context).state.uri.path;
  }

  int get selectedTab =>
      tester.widget<MonniBottomNav>(find.byType(MonniBottomNav)).selectedIndex;

  /// Moves the clock to [day] and brings the app back from the background.
  Future<void> travelTo(LocalDate day) async {
    today = day;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle();
  }

  // Data written through the repositories, to keep each case short.

  Future<Category> category(String name) async => (await tester.runAsync(
    () async =>
        (await container
                .read(categoryRepositoryProvider)
                .watchCategories(EntryKind.expense)
                .first)
            .firstWhere((c) => c.name == name),
  ))!;

  Future<RecurringItem> addItem(
    String name,
    int pesos,
    int day, {
    String category = 'Hogar',
    YearMonth? start,
    YearMonth? end,
  }) async {
    final chosen = await this.category(category);
    final item = (await tester.runAsync(
      () => _items.create(
        RecurringItemInput(
          name: name,
          amount: Money(pesos),
          categoryId: chosen.id,
          dayOfMonth: day,
          startMonth: start ?? YearMonth(2026, 1),
          endMonth: end,
        ),
      ),
    ))!;
    await settle();
    return item;
  }

  /// The four items of Figma 12:426.
  Future<void> addFour() async {
    await addItem('Arriendo', 1250000, 5);
    await addItem('Internet hogar', 89900, 10, category: 'Internet');
    await addItem('Energía', 142300, 15, category: 'Servicios');
    await addItem('Medicina prepagada', 238000, 20, category: 'Salud');
  }

  Future<void> setLimit(String category, int pesos, YearMonth month) async {
    final chosen = await this.category(category);
    await tester.runAsync(
      () => container
          .read(budgetRepositoryProvider)
          .setLimit(month, chosen.id, Money(pesos)),
    );
    await settle();
  }

  Future<void> addIncome(int pesos, LocalDate date) async {
    await tester.runAsync(() async {
      final salary =
          (await container
                  .read(categoryRepositoryProvider)
                  .watchCategories(EntryKind.income)
                  .first)
              .firstWhere((c) => c.name == 'Salario');
      await container
          .read(transactionRepositoryProvider)
          .create(
            tx.TransactionInput(
              kind: EntryKind.income,
              amount: Money(pesos),
              categoryId: salary.id,
              date: date,
            ),
          );
    });
    await settle();
  }

  /// The usual base: Hogar with a 2.000.000 limit in November, a salary
  /// of 3.800.000 on November 1 and the four items.
  Future<void> addBase() async {
    await setLimit('Hogar', 2000000, YearMonth(2026, 11));
    await addIncome(3800000, LocalDate(2026, 11, 1));
    await addFour();
  }

  Future<RecurringItem> item(String name) async =>
      (await tester.runAsync(() => _items.watchAll().first))!
          .singleWhere((i) => i.name == name);

  /// Every transaction row of the item [name], soft-deleted ones included.
  Future<List<TransactionRow>> rowsOf(String name) async {
    final id = (await tester.runAsync(
      () async =>
          (await container
                  .read(databaseProvider)
                  .select(container.read(databaseProvider).recurringItems)
                  .get())
              .singleWhere((i) => i.name == name)
              .id,
    ))!;
    final db = container.read(databaseProvider);
    return (await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.recurringItemId.equals(id))).get(),
    ))!;
  }

  // Actions through the UI.

  Finder _fixedCard(String name) =>
      find.byWidgetPredicate((w) => w is MonniFixedCard && w.name == name);

  /// «Marcar pagado» on Gastos fijos → «Confirmar pago», with [adjusted]
  /// typed after «¿El valor cambió este mes?».
  Future<void> pay(String name, {int? adjusted}) async {
    await tester.tap(
      find.descendant(
        of: _fixedCard(name),
        matching: find.text(_l10n.recurringMarkPaid),
      ),
    );
    await tester.pumpAndSettle();
    await confirmSheet(adjusted: adjusted);
  }

  /// Fills the open «Confirmar pago» and confirms it.
  Future<void> confirmSheet({int? adjusted}) async {
    expect(find.byType(RecurringPaySheet), findsOneWidget);
    if (adjusted != null) {
      await tester.tap(
        find.descendant(
          of: find.byType(RecurringPaySheet),
          matching: find.byType(MonniSwitch),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(RecurringPaySheet),
          matching: find.byType(TextField),
        ),
        '$adjusted',
      );
      await tester.pump();
    }
    await tester.tap(find.text(_l10n.recurringPayConfirm));
    await settle();
  }

  /// «Deshacer» on the Pagados tab.
  Future<void> undo(String name) async {
    await openPaidTab();
    await tester.tap(
      find.descendant(
        of: _fixedCard(name),
        matching: find.text(_l10n.recurringUndo),
      ),
    );
    await settle();
  }

  /// Opens the edit screen of [name] from its card on the current tab.
  Future<void> openEdit(String name) async {
    await tester.tap(
      find.descendant(of: _fixedCard(name), matching: find.text(name)),
    );
    await settle();
    expect(find.text(_l10n.recurringEditTitle), findsOneWidget);
  }

  Finder _formField(String label) => find.descendant(
    of: find.widgetWithText(MonniFormInputRow, label),
    matching: find.byType(TextField),
  );

  Future<void> saveEdit() async {
    await tester.ensureVisible(find.text(_l10n.recurringFormSaveEdit));
    await tester.tap(find.text(_l10n.recurringFormSaveEdit));
    await settle();
  }

  Future<void> editAmount(String name, int pesos) async {
    await openEdit(name);
    await tester.enterText(
      _formField(_l10n.recurringFormAmountLabel),
      '$pesos',
    );
    await tester.pump();
    await saveEdit();
  }

  Future<void> pause(String name) async {
    await openEdit(name);
    final active = find.descendant(
      of: find.widgetWithText(MonniFormRow, _l10n.recurringFormActiveLabel),
      matching: find.byType(MonniSwitch),
    );
    await tester.ensureVisible(active);
    await tester.tap(active);
    await tester.pump();
    await saveEdit();
  }

  Future<void> delete(String name) async {
    await openEdit(name);
    await tester.ensureVisible(find.text(_l10n.recurringFormDelete));
    await tester.tap(find.text(_l10n.recurringFormDelete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.recurringDeleteConfirm));
    await settle();
  }

  // What Gastos fijos shows.

  List<(String, int)> get tabs => [
    for (final tab
        in tester.widget<MonniCountTabs>(find.byType(MonniCountTabs)).tabs)
      (tab.label, tab.count),
  ];

  /// «Próximos pagos» or «Pagado este mes».
  (String, String) get highlight {
    final card = tester.widget<MonniHighlightCard>(
      find.byType(MonniHighlightCard),
    );
    return (card.label, card.value);
  }

  List<(String, MonniFixedCardStatus, String, String)> get fixedCards => [
    for (final card in tester.widgetList<MonniFixedCard>(
      find.byType(MonniFixedCard),
    ))
      (card.name, card.status, card.detail, card.amount),
  ];

  String get overline =>
      tester.widget<MonniPageHeader>(find.byType(MonniPageHeader)).overline;

  MonniEmptyState get emptyState =>
      tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));

  // What Inicio shows.

  List<(String, MonniBillStatus, String, String)> get bills => [
    for (final card in tester.widgetList<MonniBillCard>(
      find.byType(MonniBillCard),
    ))
      (card.name, card.status, card.dateLabel, card.amount),
  ];

  bool get showsUpcoming =>
      find.text(_l10n.homeUpcomingTitle).evaluate().isNotEmpty;

  String get available =>
      tester.widget<MonniSummaryCard>(find.byType(MonniSummaryCard)).amount;

  // What Movimientos and Inicio list.

  List<(String, String)> get movements => [
    for (final row in tester.widgetList<MonniMovementRow>(
      find.byType(MonniMovementRow),
    ))
      (row.title, row.amount),
  ];

  // What Presupuesto shows.

  MonniBudgetSummaryCard get budget => tester.widget<MonniBudgetSummaryCard>(
    find.byType(MonniBudgetSummaryCard),
  );

  /// Spent label of the budget row [name].
  String budgetRow(String name) => tester
      .widgetList<MonniBudgetRow>(find.byType(MonniBudgetRow))
      .singleWhere((r) => r.name == name)
      .spentLabel;

  void expectNoErrors() => expect(tester.takeException(), isNull);
}

Future<_App> _start(
  WidgetTester tester, {
  Size size = const Size(390, 2400),
  LocalDate? today,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late _App app;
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
        todayProvider.overrideWithValue(() => app.today),
        // One second per read: rows saved the same day keep their order.
        nowProvider.overrideWithValue(
          () => now = now.add(const Duration(seconds: 1)),
        ),
      ],
    ),
  ))!;
  addTearDown(container.dispose);
  app = _App(tester, container);
  if (today != null) app.today = today;
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MonniApp()),
  );
  await app.settle();
  expect(find.byType(HomeScreen), findsOneWidget);
  return app;
}

void main() {
  testWidgets('1. no fixed expenses: the empty state, no section on Inicio, '
      'and «Agregar gasto fijo» opens the form', (tester) async {
    final app = await _start(tester);

    expect(app.showsUpcoming, isFalse);
    final tiles = tester.getRect(find.byType(MonniStatTile).first);
    final latest = tester.getRect(find.byType(MonniSectionTitle));
    expect(latest.top - tiles.bottom, closeTo(28, 0.5));

    await app.openRecurring();
    expect(app.emptyState.title, 'Aún no tienes gastos fijos');
    expect(app.emptyState.actionLabel, _l10n.recurringEmptyAction);

    await tester.tap(find.text(_l10n.recurringEmptyAction));
    await app.settle();
    expect(app.location, recurringNewRoute);
    expect(find.text(_l10n.recurringNewTitle), findsOneWidget);
    app.expectNoErrors();
  });

  testWidgets('2. a fixed expense made in the form shows on Pendientes, in '
      'Próximos pagos and on Inicio', (tester) async {
    final app = await _start(tester);
    await app.setLimit('Hogar', 2000000, YearMonth(2026, 11));
    await app.openRecurring();
    await tester.tap(find.text(_l10n.recurringEmptyAction));
    await app.settle();

    await tester.enterText(
      app._formField(_l10n.recurringFormNameLabel),
      'Arriendo',
    );
    await tester.enterText(
      app._formField(_l10n.recurringFormAmountLabel),
      '1250000',
    );
    await tester.enterText(app._formField(_l10n.recurringFormDayLabel), '5');
    await tester.tap(find.text(_l10n.recurringFormCategoryPlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(MonniCategoryOption),
        matching: find.text('Hogar'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.recurringFormSaveNew));
    await app.settle();

    expect(app.location, recurringRoute);
    expect(app.tabs, [('Pendientes', 1), ('Pagados', 0)]);
    expect(app.highlight, ('Próximos pagos', _pesos(1250000)));
    expect(app.fixedCards, [
      (
        'Arriendo',
        MonniFixedCardStatus.pending,
        'Vence el 5 de noviembre',
        _pesos(1250000),
      ),
    ]);
    final saved = await app.item('Arriendo');
    expect(saved.amount, const Money(1250000));
    expect(saved.categoryId, (await app.category('Hogar')).id);
    expect(saved.startMonth, YearMonth(2026, 11));

    await app.openHome();
    expect(app.bills, [
      ('Arriendo', MonniBillStatus.upcoming, '05 Nov', _pesos(1250000)),
    ]);
    app.expectNoErrors();
  });

  testWidgets('3. day 31 is due on the last day of a shorter month', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.addItem('Seguro', 90000, 31);

    await app.openRecurring();
    expect(app.fixedCards.single.$3, 'Vence el 30 de noviembre');
    await app.openHome();
    expect(app.bills.single.$3, '30 Nov');

    await app.travelTo(LocalDate(2027, 2, 1));
    expect(app.bills.single.$3, '28 Feb');
    await app.openRecurring();
    expect(app.fixedCards.single.$3, 'Vence el 28 de febrero');
  });

  testWidgets('4. paying the usual amount: Pagados, out of Inicio, a fixed '
      'movement, a lower available and a fuller budget', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    expect(app.available, _pesos(3800000));

    await app.openRecurring();
    await app.pay('Arriendo');

    expect(app.tabs, [('Pendientes', 3), ('Pagados', 1)]);
    expect(app.highlight.$2, _pesos(89900 + 142300 + 238000));
    await app.openPaidTab();
    expect(app.highlight, ('Pagado este mes', _pesos(1250000)));
    expect(app.fixedCards, [
      (
        'Arriendo',
        MonniFixedCardStatus.paid,
        'Pagado el 4 de noviembre',
        _pesos(1250000),
      ),
    ]);

    final rows = await app.rowsOf('Arriendo');
    expect(rows, hasLength(1));
    expect(rows.single.isFixed, isTrue);
    expect(rows.single.amount, 1250000);
    expect(rows.single.date, '2026-11-04');
    expect(rows.single.categoryId, (await app.category('Hogar')).id);
    expect(rows.single.deletedAt, isNull);

    await app.openHome();
    expect(app.bills.map((b) => b.$1), [
      'Internet hogar',
      'Energía',
      'Medicina prepagada',
    ]);
    expect(app.available, _pesos(3800000 - 1250000));

    await app.openMovements();
    expect(app.movements, contains(('Arriendo', _signed(-1250000))));

    await app.openBudget();
    expect(app.budget.spent, _pesos(1250000));
    expect(app.budget.available, _pesos(750000));
    expect(app.budgetRow('Hogar'), _pesos(1250000));
    app.expectNoErrors();
  });

  testWidgets('5. paying an adjusted amount keeps the usual one; next month '
      'is due at the usual amount', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();

    await app.pay('Arriendo', adjusted: 1300000);

    expect((await app.rowsOf('Arriendo')).single.amount, 1300000);
    expect((await app.item('Arriendo')).amount, const Money(1250000));
    await app.openPaidTab();
    expect(app.fixedCards.single.$4, _pesos(1300000));
    expect(app.highlight.$2, _pesos(1300000));

    await app.openBudget();
    expect(app.budgetRow('Hogar'), _pesos(1300000));

    await app.travelTo(LocalDate(2026, 12, 1));
    await app.openRecurring();
    final rent = app.fixedCards.singleWhere((c) => c.$1 == 'Arriendo');
    expect(rent.$2, MonniFixedCardStatus.pending);
    expect(rent.$4, _pesos(1250000));
  });

  testWidgets('6. paying twice in a row leaves one payment', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();

    // (a) Two taps on «Confirmar pago».
    await tester.tap(
      find.descendant(
        of: app._fixedCard('Arriendo'),
        matching: find.text(_l10n.recurringMarkPaid),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.recurringPayConfirm));
    await tester.tap(find.text(_l10n.recurringPayConfirm), warnIfMissed: false);
    await app.settle();
    expect(await app.rowsOf('Arriendo'), hasLength(1));

    // (b) The use case twice at once: the same payment comes back.
    final internet = await app.item('Internet hogar');
    final markPaid = app.container.read(markRecurringPaidProvider);
    // Started like the screen starts it; settling lets Drift finish.
    final firstCall = markPaid(
      item: internet,
      month: YearMonth(2026, 11),
      today: _nov4,
    );
    final secondCall = markPaid(
      item: internet,
      month: YearMonth(2026, 11),
      today: _nov4,
    );
    await app.settle();
    final first = await firstCall;
    final second = await secondCall;
    await app.settle();
    expect(second.id, first.id);
    expect(await app.rowsOf('Internet hogar'), hasLength(1));
    expect(app.tabs.last, ('Pagados', 2));
  });

  testWidgets('7. Deshacer: back to Pendientes, soft deleted out of '
      'Movimientos, totals and budget restored; paying again asks the '
      'amount again', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo', adjusted: 1300000);

    await app.undo('Arriendo');

    expect(app.tabs, [('Pendientes', 4), ('Pagados', 0)]);
    expect(app.highlight, ('Pagado este mes', _pesos(0)));
    await app.openPendingTab();
    expect(app.highlight.$2, _pesos(1250000 + 89900 + 142300 + 238000));
    final rows = await app.rowsOf('Arriendo');
    expect(rows, hasLength(1));
    expect(rows.single.deletedAt, isNotNull);

    await app.openMovements();
    expect(app.movements.map((m) => m.$1), isNot(contains('Arriendo')));
    await app.openBudget();
    expect(app.budget.spent, _pesos(0));
    expect(app.budgetRow('Hogar'), _pesos(0));
    await app.openHome();
    expect(app.available, _pesos(3800000));
    expect(app.bills.first.$1, 'Arriendo');

    // Paying again starts from the usual amount, the switch off.
    await app.openRecurring();
    await tester.tap(
      find.descendant(
        of: app._fixedCard('Arriendo'),
        matching: find.text(_l10n.recurringMarkPaid),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MonniSwitch>(
            find.descendant(
              of: find.byType(RecurringPaySheet),
              matching: find.byType(MonniSwitch),
            ),
          )
          .value,
      isFalse,
    );
    expect(
      find.descendant(
        of: find.byType(RecurringPaySheet),
        matching: find.text(_pesos(1250000)),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(RecurringPaySheet),
        matching: find.text(_pesos(1300000)),
      ),
      findsNothing,
    );
  });

  testWidgets('8. overdue and «Vence hoy» come first, with their words, on '
      'Pendientes and Inicio', (tester) async {
    final app = await _start(tester, today: LocalDate(2026, 11, 10));
    await app.addFour();

    await app.openRecurring();
    expect(app.fixedCards.map((c) => (c.$1, c.$2, c.$3)), [
      (
        'Arriendo',
        MonniFixedCardStatus.overdue,
        _l10n.recurringOverdueOn(_day(2026, 11, 5)),
      ),
      ('Internet hogar', MonniFixedCardStatus.dueToday, 'Vence hoy'),
      ('Energía', MonniFixedCardStatus.pending, 'Vence el 15 de noviembre'),
      (
        'Medicina prepagada',
        MonniFixedCardStatus.pending,
        'Vence el 20 de noviembre',
      ),
    ]);
    expect(app.fixedCards.first.$3, 'Venció el 5 de noviembre');

    await app.openHome();
    expect(app.bills.map((b) => (b.$1, b.$2, b.$3)), [
      ('Arriendo', MonniBillStatus.overdue, 'Venció 05 Nov'),
      ('Internet hogar', MonniBillStatus.dueToday, 'Vence hoy'),
      ('Energía', MonniBillStatus.upcoming, '15 Nov'),
    ]);
  });

  testWidgets('9. everything paid: «Todo al día» on Pendientes and Inicio, '
      'Pagados lists all', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    for (final name in [
      'Arriendo',
      'Internet hogar',
      'Energía',
      'Medicina prepagada',
    ]) {
      await app.pay(name);
    }

    expect(app.tabs, [('Pendientes', 0), ('Pagados', 4)]);
    expect(app.emptyState.title, 'Todo al día');
    await app.openPaidTab();
    // Same day: by name.
    expect(app.fixedCards.map((c) => c.$1), [
      'Arriendo',
      'Energía',
      'Internet hogar',
      'Medicina prepagada',
    ]);
    expect(app.highlight.$2, _pesos(1250000 + 89900 + 142300 + 238000));

    await app.openHome();
    expect(app.bills, isEmpty);
    final notice = tester.widget<MonniNotice>(find.byType(MonniNotice));
    expect(notice.title, 'Todo al día');
    expect(notice.description, 'No tienes pagos fijos pendientes este mes.');
    expect(find.text(_l10n.homeUpcomingTitle), findsOneWidget);
  });

  testWidgets('10. pausing an unpaid item takes it out of Pendientes and '
      'Inicio', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();

    await app.pause('Arriendo');

    expect(app.location, recurringRoute);
    expect(app.tabs, [('Pendientes', 3), ('Pagados', 0)]);
    expect(app.highlight.$2, _pesos(89900 + 142300 + 238000));
    expect(app.fixedCards.map((c) => c.$1), isNot(contains('Arriendo')));
    expect((await app.item('Arriendo')).isActive, isFalse);
    await app.openHome();
    expect(app.bills.map((b) => b.$1), [
      'Internet hogar',
      'Energía',
      'Medicina prepagada',
    ]);
  });

  testWidgets('11. pausing a paid item keeps its payment in Pagados and '
      'Movimientos', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo');
    await app.openPaidTab();

    await app.pause('Arriendo');

    expect(app.tabs, [('Pendientes', 3), ('Pagados', 1)]);
    await app.openPaidTab();
    expect(app.fixedCards.single.$1, 'Arriendo');
    expect(app.highlight.$2, _pesos(1250000));
    await app.openPendingTab();
    expect(app.fixedCards.map((c) => c.$1), isNot(contains('Arriendo')));
    await app.openMovements();
    expect(app.movements, contains(('Arriendo', _signed(-1250000))));
  });

  testWidgets('12. deleting an item with a payment keeps the payment in '
      'Pagados, Movimientos and the budget', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo');

    await app.openPaidTab();
    await app.delete('Arriendo');

    expect(app.location, recurringRoute);
    expect(app.tabs, [('Pendientes', 3), ('Pagados', 1)]);
    await app.openPaidTab();
    expect(app.fixedCards.single.$1, 'Arriendo');
    expect(app.fixedCards.single.$4, _pesos(1250000));
    expect((await app.rowsOf('Arriendo')).single.deletedAt, isNull);
    await app.openMovements();
    expect(app.movements, contains(('Arriendo', _signed(-1250000))));
    await app.openBudget();
    expect(app.budgetRow('Hogar'), _pesos(1250000));
    await app.openHome();
    expect(app.bills.map((b) => b.$1), isNot(contains('Arriendo')));
  });

  testWidgets('13. editing the amount of a paid item leaves its payment; '
      'the next month uses the new amount', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo');
    await app.openPaidTab();

    await app.editAmount('Arriendo', 1400000);

    expect((await app.item('Arriendo')).amount, const Money(1400000));
    expect((await app.rowsOf('Arriendo')).single.amount, 1250000);
    await app.openPaidTab();
    expect(app.fixedCards.single.$4, _pesos(1250000));
    expect(app.highlight.$2, _pesos(1250000));
    await app.openBudget();
    expect(app.budgetRow('Hogar'), _pesos(1250000));

    await app.travelTo(LocalDate(2026, 12, 1));
    await app.openRecurring();
    expect(
      app.fixedCards.singleWhere((c) => c.$1 == 'Arriendo').$4,
      _pesos(1400000),
    );
  });

  testWidgets('14. editing the amount of an unpaid item changes this month', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();

    await app.editAmount('Arriendo', 1400000);

    expect(
      app.fixedCards.singleWhere((c) => c.$1 == 'Arriendo').$4,
      _pesos(1400000),
    );
    expect(app.highlight.$2, _pesos(1400000 + 89900 + 142300 + 238000));
    await app.openHome();
    expect(app.bills.first.$4, _pesos(1400000));
  });

  testWidgets('15. a new month: everything is due again and last month '
      'payments stay out', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo');
    await app.pay('Energía');

    await app.travelTo(LocalDate(2026, 12, 1));
    await app.openRecurring();

    expect(app.overline, 'Diciembre 2026');
    expect(app.tabs, [('Pendientes', 4), ('Pagados', 0)]);
    expect(app.fixedCards.first, (
      'Arriendo',
      MonniFixedCardStatus.pending,
      'Vence el 5 de diciembre',
      _pesos(1250000),
    ));
    await app.openPaidTab();
    expect(app.fixedCards, isEmpty);
    expect(app.emptyState.title, _l10n.recurringNoPaymentsTitle);

    await app.openHome();
    expect(app.bills.map((b) => b.$3), ['05 Dic', '10 Dic', '15 Dic']);
  });

  testWidgets('16a. the open Gastos fijos follows the clock into the new '
      'month', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo');

    await app.travelTo(LocalDate(2026, 12, 1));

    expect(app.overline, 'Diciembre 2026');
    expect(app.tabs, [('Pendientes', 4), ('Pagados', 0)]);
  });

  testWidgets(
    '16b. the open Inicio follows the clock: its cards turn '
    'overdue and «Vence hoy» in place',
    skip: true, // QA-06
    (tester) async {
      // QA-06: MonniBillRow keeps a card at its old height when its text
      // grows in place («10 Dic» → «Vence hoy»), and the card overflows.
      final app = await _start(tester);
      await app.addBase();

      await app.travelTo(LocalDate(2026, 11, 10));

      expect(app.bills.map((b) => (b.$1, b.$2)), [
        ('Arriendo', MonniBillStatus.overdue),
        ('Internet hogar', MonniBillStatus.dueToday),
        ('Energía', MonniBillStatus.upcoming),
      ]);
      app.expectNoErrors();
    },
  );

  testWidgets('17. crossing the year: December 2026 → January 2027', (
    tester,
  ) async {
    final app = await _start(tester, today: LocalDate(2026, 12, 31));
    await app.addItem('Arriendo', 1250000, 5);
    await app.addItem('Seguro', 90000, 10, end: YearMonth(2026, 12));
    await app.addItem('Curso', 350000, 15, start: YearMonth(2027, 1));
    await app.openRecurring();
    expect(app.overline, 'Diciembre 2026');
    expect(app.fixedCards.map((c) => c.$1), ['Arriendo', 'Seguro']);
    await app.pay('Arriendo');
    expect((await app.rowsOf('Arriendo')).single.date, '2026-12-31');

    await app.travelTo(LocalDate(2027, 1, 1));

    expect(app.overline, 'Enero 2027');
    expect(app.tabs, [('Pendientes', 2), ('Pagados', 0)]);
    expect(app.fixedCards.map((c) => (c.$1, c.$3)), [
      ('Arriendo', 'Vence el 5 de enero'),
      ('Curso', 'Vence el 15 de enero'),
    ]);
    await app.openHome();
    expect(app.bills.map((b) => (b.$1, b.$3)), [
      ('Arriendo', '05 Ene'),
      ('Curso', '15 Ene'),
    ]);
  });

  testWidgets('18. more than 3 pending: Inicio shows 3 and «Ver todos» opens '
      'Gastos fijos with all of them', (tester) async {
    final app = await _start(tester);
    await app.addBase();

    expect(app.bills, hasLength(3));
    expect(
      find.descendant(
        of: find.byType(UpcomingRecurring),
        matching: find.textContaining('+'),
      ),
      findsNothing,
    );

    await tester.tap(find.text(_l10n.homeSeeAll).first);
    await app.settle();

    expect(app.location, recurringRoute);
    expect(app.selectedTab, 3);
    expect(app.tabs.first, ('Pendientes', 4));
    expect(app.fixedCards, hasLength(4));
  });

  testWidgets('19. paying from Inicio: the sheet over the bar, then the card '
      'leaves and shows in Pagados', (tester) async {
    final app = await _start(tester);
    await app.addBase();

    await tester.tap(find.text('Internet hogar'));
    await tester.pumpAndSettle();
    expect(find.text(_l10n.recurringPayConfirm).hitTestable(), findsOneWidget);
    await app.confirmSheet();

    expect(app.bills.map((b) => b.$1), [
      'Arriendo',
      'Energía',
      'Medicina prepagada',
    ]);
    expect(app.available, _pesos(3800000 - 89900));
    await app.openRecurring();
    expect(app.tabs.last, ('Pagados', 1));
  });

  testWidgets('20. an item that starts next month: nothing this month', (
    tester,
  ) async {
    final app = await _start(tester);
    await app.addItem('Curso', 350000, 15, start: YearMonth(2026, 12));

    expect(app.showsUpcoming, isFalse);
    await app.openRecurring();
    expect(app.emptyState.title, _l10n.recurringEmptyTitle);

    await app.travelTo(LocalDate(2026, 12, 1));
    expect(app.fixedCards.single.$1, 'Curso');
  });

  testWidgets('21. at 200% on a 320 px phone nothing overflows: Inicio, both '
      'tabs, the sheet with a new amount and the form', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await _start(tester, size: const Size(320, 4000));
    await app.addBase();
    app.expectNoErrors();
    expect(app.bills, hasLength(3));

    await app.openRecurring();
    app.expectNoErrors();
    await app.pay('Arriendo', adjusted: 1300000);
    app.expectNoErrors();
    await app.openPaidTab();
    app.expectNoErrors();

    await app.openPendingTab();
    await app.openEdit('Energía');
    app.expectNoErrors();
  });

  testWidgets('22. a long amount is never cut', (tester) async {
    final app = await _start(tester);
    const huge = 99999999999;
    await app.addItem('Seguro del carro', huge, 28, category: 'Transporte');

    expect(app.bills.single.$4, _pesos(huge));
    expect(find.text(_pesos(huge)), findsOneWidget);
    await app.openRecurring();
    expect(app.highlight.$2, _pesos(huge));
    await app.pay('Seguro del carro');
    await app.openPaidTab();
    expect(app.fixedCards.single.$4, _pesos(huge));
    app.expectNoErrors();
  });

  testWidgets('23. paying again after an undo writes a new movement; the '
      'undone one stays deleted', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();
    await app.pay('Arriendo', adjusted: 1300000);
    await app.undo('Arriendo');
    await app.openPendingTab();

    await app.pay('Arriendo');

    final rows = await app.rowsOf('Arriendo');
    expect(rows, hasLength(2));
    expect(rows.where((r) => r.deletedAt == null).map((r) => r.amount), [
      1250000,
    ]);
    expect(rows.where((r) => r.deletedAt != null).map((r) => r.amount), [
      1300000,
    ]);
    await app.openMovements();
    expect(app.movements.where((m) => m.$1 == 'Arriendo'), [
      ('Arriendo', _signed(-1250000)),
    ]);
  });

  testWidgets('24. a payment in a category without a limit stays out of the '
      'budget summary and shows as «sin tope»', (tester) async {
    final app = await _start(tester);
    await app.addBase();
    await app.openRecurring();

    await app.pay('Internet hogar');

    await app.openBudget();
    expect(app.budget.spent, _pesos(0));
    expect(app.budget.available, _pesos(2000000));
    expect(app.budgetRow('Internet'), _pesos(89900));
    await app.openHome();
    expect(app.available, _pesos(3800000 - 89900));
  });
}
