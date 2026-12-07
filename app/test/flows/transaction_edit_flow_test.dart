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
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/fake_first_use_repository.dart';

/// End to end: editing, deleting and undoing a movement on the real app,
/// router and an in-memory database, with the clock fixed on Wednesday,
/// November 4, 2026.
final _l10n = lookupAppLocalizations(const Locale('es'));
const _money = MoneyFormat();
final _today = LocalDate(2026, 11, 4);
final _nov = YearMonth(2026, 11);

String _plain(int pesos) => _money.format(Money(pesos));
String _signed(int pesos) => _money.formatSigned(Money(pesos));

final class _App {
  _App(this.tester, this.container);

  final WidgetTester tester;
  final ProviderContainer container;

  TransactionRepository get transactions =>
      container.read(transactionRepositoryProvider);

  /// Lets the Drift streams emit, then rebuilds.
  Future<void> settle() async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<T> run<T>(Future<T> Function() body) async =>
      (await tester.runAsync(body)) as T;

  Future<void> openTab(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(MonniBottomNav),
        matching: find.text(label),
      ),
    );
    await settle();
  }

  /// Path of the top route, including routes opened with `push`.
  String get location {
    final context = tester.element(find.byType(Navigator).first);
    return GoRouter.of(context).state.uri.path;
  }

  Future<Category> category(String name) async => (await run(
    () => container
        .read(categoryRepositoryProvider)
        .watchCategories(EntryKind.expense)
        .first,
  )).firstWhere((c) => c.name == name);

  Future<Transaction> seed(int pesos, String category, LocalDate date) async {
    final chosen = await this.category(category);
    final saved = await run(
      () => transactions.create(
        TransactionInput(
          kind: EntryKind.expense,
          amount: Money(pesos),
          categoryId: chosen.id,
          date: date,
        ),
      ),
    );
    await settle();
    return saved;
  }

  Future<Transaction> byId(String id) async =>
      (await run<Transaction?>(() => transactions.findById(id)))!;

  /// Taps the movement row titled [title] and waits for the edit screen.
  Future<void> openRow(String title) async {
    await tester.tap(find.widgetWithText(MonniMovementRow, title).first);
    await settle();
  }

  Future<void> typeAmount(String digits) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(MonniAmountInput),
        matching: find.byType(TextField),
      ),
      digits,
    );
    await tester.pump();
  }

  /// Taps [target] and lets the real I/O behind it finish.
  Future<void> tapAndWait(Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pump();
    await settle();
  }

  List<(String, String, String)> get rows => [
    for (final r in tester.widgetList<MonniMovementRow>(
      find.byType(MonniMovementRow),
    ))
      (r.title, r.subtitle, r.amount),
  ];

  MonniSummaryCard get card =>
      tester.widget<MonniSummaryCard>(find.byType(MonniSummaryCard));

  MonniPageHeader get pageHeader =>
      tester.widget<MonniPageHeader>(find.byType(MonniPageHeader));

  List<MonniBudgetAlertLevel> get alerts => [
    for (final a in tester.widgetList<MonniBudgetAlert>(
      find.byType(MonniBudgetAlert),
    ))
      a.level,
  ];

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
  testWidgets('1. edit from Movimientos: amount, Disponible, budget and '
      'alert follow', (tester) async {
    final app = await _start(tester);
    final market = await app.category('Mercado');
    await app.run(
      () => app.container
          .read(budgetRepositoryProvider)
          .setLimit(_nov, market.id, const Money(200000)),
    );
    final saved = await app.seed(185400, 'Mercado', LocalDate(2026, 11, 2));

    // 185.400 of 200.000 is 93 %: near the limit.
    await app.openTab(_l10n.shellNavBudget);
    expect(app.alerts, [MonniBudgetAlertLevel.near]);

    await app.openTab(_l10n.shellNavTransactions);
    await app.openRow('Mercado');
    expect(app.location, '/transactions/${saved.id}/edit');
    expect(find.text(_l10n.transactionsEditTitle), findsOneWidget);
    // The bar stays, with Movimientos selected.
    expect(
      tester.widget<MonniBottomNav>(find.byType(MonniBottomNav)).selectedIndex,
      1,
    );

    await app.typeAmount('250000');
    await app.tapAndWait(find.text(_l10n.transactionsEditSave));

    expect(app.location, transactionsRoute);
    expect(app.rows, [('Mercado', 'Gasto', _signed(-250000))]);
    expect(app.pageHeader.trailingValue, _signed(-250000));
    expect((await app.byId(saved.id)).amount, const Money(250000));

    await app.openTab(_l10n.shellNavBudget);
    expect(app.alerts, [MonniBudgetAlertLevel.exceeded]);

    await app.openTab(_l10n.shellNavHome);
    expect(app.card.amount, _signed(-250000));
    app.expectNoErrors();
  });

  testWidgets('2. edit from Inicio goes back to Inicio', (tester) async {
    final app = await _start(tester);
    final saved = await app.seed(18200, 'Comida', _today);

    await app.openRow('Comida');
    expect(app.location, '/transactions/${saved.id}/edit');

    await app.typeAmount('20000');
    await app.tapAndWait(find.text(_l10n.transactionsEditSave));

    expect(app.location, homeRoute);
    expect(app.card.amount, _signed(-20000));
    expect(app.rows, [('Comida', 'Gasto · Hoy', _signed(-20000))]);
    app.expectNoErrors();
  });

  testWidgets('3. a date in another month moves it there', (tester) async {
    final app = await _start(tester);
    final saved = await app.seed(50000, 'Mercado', LocalDate(2026, 11, 2));
    await app.openTab(_l10n.shellNavTransactions);
    await app.openRow('Mercado');

    await tester.tap(find.text(_l10n.transactionsNewDateLabel));
    await tester.pumpAndSettle();
    final material = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    );
    await tester.tap(find.byTooltip(material.previousMonthTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text('31'));
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    await app.tapAndWait(find.text(_l10n.transactionsEditSave));

    expect((await app.byId(saved.id)).date, LocalDate(2026, 10, 31));
    // November no longer counts it.
    expect(app.rows, isEmpty);
    expect(app.pageHeader.trailingValue, _plain(0));
    final october = await app.run(
      () => app.transactions.watchMonthSummary(YearMonth(2026, 10)).first,
    );
    expect(october.expenses, const Money(50000));
    app.expectNoErrors();
  });

  testWidgets('4. delete asks, goes back and Deshacer brings it back', (
    tester,
  ) async {
    final app = await _start(tester);
    final saved = await app.seed(34500, 'Transporte', _today);
    await app.openTab(_l10n.shellNavTransactions);
    await app.openRow('Transporte');

    await app.tapAndWait(find.text(_l10n.transactionsEditDelete));
    expect(find.text(_l10n.transactionsEditDeleteTitle), findsOneWidget);
    await app.tapAndWait(find.text(_l10n.transactionsEditDeleteConfirm));

    expect(app.location, transactionsRoute);
    expect(app.rows, isEmpty);
    expect(app.pageHeader.trailingValue, _plain(0));
    expect((await app.byId(saved.id)).isDeleted, isTrue);
    expect(find.text(_l10n.transactionsEditDeleted), findsOneWidget);

    await app.tapAndWait(find.text(_l10n.transactionsEditUndo));

    expect(app.rows, [('Transporte', 'Gasto', _signed(-34500))]);
    expect(app.pageHeader.trailingValue, _signed(-34500));
    expect((await app.byId(saved.id)).isDeleted, isFalse);
    app.expectNoErrors();
  });

  group('a fixed expense payment', () {
    Future<(RecurringItem, RecurringPayment)> payRent(_App app) async {
      final home = await app.category('Hogar');
      final item = await app.run(
        () => app.container
            .read(recurringRepositoryProvider)
            .create(
              RecurringItemInput(
                name: 'Arriendo',
                amount: const Money(1250000),
                categoryId: home.id,
                dayOfMonth: 5,
                startMonth: _nov,
              ),
            ),
      );
      final payment = await app.run(
        () => app.container.read(markRecurringPaidProvider)(
          item: item,
          month: _nov,
          today: _today,
        ),
      );
      await app.settle();
      return (item, payment);
    }

    testWidgets('5. Deshacer pago sends it back to Pendientes', (tester) async {
      final app = await _start(tester);
      final (_, payment) = await payRent(app);
      await app.openTab(_l10n.shellNavTransactions);
      await app.openRow('Arriendo');

      expect(find.text(_l10n.transactionsEditPaymentTitle), findsOneWidget);
      expect(find.text(_l10n.transactionsEditDelete), findsNothing);
      await app.tapAndWait(find.text(_l10n.transactionsEditUndoPayment));

      expect(app.location, transactionsRoute);
      expect(app.rows, isEmpty);
      expect((await app.byId(payment.id)).isDeleted, isTrue);
      expect(find.text(_l10n.transactionsEditPaymentUndone), findsOneWidget);

      await app.openTab(_l10n.shellNavRecurring);
      final card = tester.widget<MonniFixedCard>(find.byType(MonniFixedCard));
      expect(card.name, 'Arriendo');
      expect(card.status, isNot(MonniFixedCardStatus.paid));
      app.expectNoErrors();
    });

    testWidgets('6. editing its amount changes only this month', (
      tester,
    ) async {
      final app = await _start(tester);
      final (item, payment) = await payRent(app);
      await app.openTab(_l10n.shellNavTransactions);
      await app.openRow('Arriendo');

      await app.typeAmount('1300000');
      await app.tapAndWait(find.text(_l10n.transactionsEditSave));

      final edited = await app.byId(payment.id);
      expect(edited.amount, const Money(1300000));
      expect(edited.recurringItemId, item.id);
      final template = await app.run(
        () => app.container.read(recurringRepositoryProvider).findById(item.id),
      );
      expect(template!.amount, const Money(1250000));
      expect(app.rows.single.$3, _signed(-1300000));
      app.expectNoErrors();
    });
  });
}
