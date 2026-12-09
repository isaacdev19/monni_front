import 'package:app/main.dart';
import 'package:app/src/bootstrap.dart';
import 'package:app/src/categories/categories_providers.dart';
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
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import 'support/fake_first_use_repository.dart';

/// The real Spanish strings, read from the ARB through the generated class.
final _l10n = lookupAppLocalizations(const Locale('es'));

/// Tab label, screen type, text the screen shows and route, left to right.
final _tabs = [
  // Inicio has no title in Figma: the logo shows the app name instead.
  (_l10n.shellNavHome, HomeScreen, _l10n.appTitle, homeRoute),
  (
    _l10n.shellNavTransactions,
    TransactionsScreen,
    _l10n.transactionsScreenTitle,
    transactionsRoute,
  ),
  (_l10n.shellNavBudget, BudgetScreen, _l10n.budgetScreenTitle, budgetRoute),
  (
    _l10n.shellNavRecurring,
    RecurringScreen,
    _l10n.recurringScreenTitle,
    recurringRoute,
  ),
];

/// The app on an in-memory database with the default categories.
Future<ProviderContainer> _pumpApp(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(390, 1100)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = (await tester.runAsync(
    () => bootstrap(
      overrides: [
        firstUseRepositoryProvider.overrideWithValue(FakeFirstUseRepository()),
        databaseExecutorProvider.overrideWithValue(
          // Closing streams right away leaves no Drift timer behind when a
          // test ends with a screen still open.
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        ),
      ],
    ),
  ))!;
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MonniApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Presses the system back button (Android) or swipes back (iOS).
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Path of the top route, including routes opened with `push`.
String _location(WidgetTester tester) {
  final context = tester.element(find.byType(Navigator).first);
  return GoRouter.of(context).state.uri.path;
}

int _selectedIndex(WidgetTester tester) =>
    tester.widget<MonniBottomNav>(find.byType(MonniBottomNav)).selectedIndex;

/// Finds the tab label inside the bottom nav, not the screen title.
Finder _tabLabel(String label) => find.descendant(
  of: find.byType(MonniBottomNav),
  matching: find.text(label),
);

void main() {
  testWidgets('starts on the home tab', (tester) async {
    await _pumpApp(tester);

    expect(_location(tester), homeRoute);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_selectedIndex(tester), 0);
  });

  testWidgets('each tab shows its screen', (tester) async {
    await _pumpApp(tester);

    // Visit every tab, then come back to the first one.
    for (final (index, (label, screen, title, route)) in [
      ..._tabs.skip(1),
      _tabs.first,
    ].indexed) {
      await tester.tap(_tabLabel(label));
      await tester.pumpAndSettle();

      expect(_location(tester), route, reason: 'tab $label');
      expect(find.byType(screen), findsOneWidget, reason: 'tab $label');
      expect(
        find.descendant(of: find.byType(screen), matching: find.text(title)),
        findsOneWidget,
        reason: 'tab $label',
      );
      expect(_selectedIndex(tester), (index + 1) % _tabs.length);
      for (final (_, other, _, _) in _tabs) {
        if (other != screen) expect(find.byType(other), findsNothing);
      }
    }
  });

  testWidgets('"+" opens /transactions/new over the tab, with the bar '
      'marking Movimientos, and back returns', (tester) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavBudget));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();

    expect(_location(tester), newTransactionRoute);
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(find.text(_l10n.transactionsNewTitle), findsOneWidget);
    expect(find.byType(MonniBottomNav), findsOneWidget);
    expect(_selectedIndex(tester), 1);
    expect(find.byType(BackButton), findsNothing);

    await _systemBack(tester);

    expect(_location(tester), budgetRoute);
    expect(find.byType(BudgetScreen), findsOneWidget);
    expect(_selectedIndex(tester), 2);
  });

  testWidgets('"+" on /transactions/new does not stack another form', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavBudget));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsOneWidget);

    await _systemBack(tester);
    expect(_location(tester), budgetRoute);
  });

  testWidgets('the Ver más sheet opens above the bottom nav', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_l10n.transactionsNewSeeMore));
    await tester.pumpAndSettle();

    final sheet = tester.element(find.byType(MonniBottomSheet));
    final shell = tester.element(find.byType(MonniBottomNav));
    expect(Navigator.of(sheet), same(Navigator.of(shell, rootNavigator: true)));
  });

  testWidgets('saving returns to the tab where "+" was pressed', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavRecurring));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(MonniAmountInput),
        matching: find.byType(TextField),
      ),
      '45000',
    );
    await tester.tap(find.widgetWithText(MonniCategoryOption, 'Mercado'));
    await tester.pump();
    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.pumpAndSettle();

    expect(_location(tester), recurringRoute);
    expect(_selectedIndex(tester), 3);
    final saved = (await tester.runAsync(
      () => container
          .read(transactionRepositoryProvider)
          .watchMonth(YearMonth.of(LocalDate.today()))
          .first,
    ))!;
    expect(saved.single.amount, const Money(45000));
  });

  testWidgets('"Ver todos" on Inicio opens Movimientos', (tester) async {
    final container = await _pumpApp(tester);
    await tester.runAsync(() async {
      final market =
          (await container
                  .read(categoryRepositoryProvider)
                  .watchCategories(EntryKind.expense)
                  .first)
              .first;
      await container
          .read(transactionRepositoryProvider)
          .create(
            TransactionInput(
              kind: EntryKind.expense,
              amount: const Money(45000),
              categoryId: market.id,
              date: LocalDate.today(),
            ),
          );
    });
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_l10n.homeSeeAll));
    await tester.pumpAndSettle();

    expect(_location(tester), transactionsRoute);
    expect(find.byType(TransactionsScreen), findsOneWidget);
    expect(_selectedIndex(tester), 1);
  });

  testWidgets('a movement saved from Inicio shows up on Inicio', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(find.byType(MonniEmptyState), findsOneWidget);
    expect(find.text(_l10n.homeSeeAll), findsNothing);

    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(MonniAmountInput),
        matching: find.byType(TextField),
      ),
      '45000',
    );
    await tester.tap(find.widgetWithText(MonniCategoryOption, 'Mercado'));
    await tester.pump();
    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(_location(tester), homeRoute);
    expect(
      tester.widget<MonniMovementRow>(find.byType(MonniMovementRow)).title,
      'Mercado',
    );
    expect(
      tester.widget<MonniStatTile>(find.byType(MonniStatTile).last).value,
      const MoneyFormat().format(const Money(45000)),
    );
    expect(find.text(_l10n.homeSeeAll), findsOneWidget);
  });

  testWidgets('«Crear presupuesto» opens /budget/edit full screen, and '
      '«Cancelar» comes back', (tester) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavBudget));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_l10n.budgetEmptyAction));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(_location(tester), budgetEditRoute);
    expect(find.byType(BudgetEditScreen), findsOneWidget);
    // Over the shell: the edit screen covers the bar.
    expect(
      find.descendant(
        of: find.byType(BudgetEditScreen),
        matching: find.byType(MonniBottomNav),
      ),
      findsNothing,
    );
    expect(find.byType(MonniBottomNav).hitTestable(), findsNothing);

    await tester.tap(find.text(_l10n.budgetEditCancel));
    await tester.pumpAndSettle();

    expect(_location(tester), budgetRoute);
    expect(find.byType(BudgetScreen), findsOneWidget);
    expect(_selectedIndex(tester), 2);
  });

  testWidgets('«Agregar gasto fijo» opens /recurring/new full screen, and '
      '«Cancelar» comes back', (tester) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavRecurring));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text(_l10n.recurringEmptyTitle), findsOneWidget);

    await tester.tap(find.text(_l10n.recurringEmptyAction));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(_location(tester), recurringNewRoute);
    expect(find.byType(RecurringFormScreen), findsOneWidget);
    expect(find.text(_l10n.recurringNewTitle), findsOneWidget);
    expect(find.byType(MonniBottomNav).hitTestable(), findsNothing);

    await tester.tap(find.text(_l10n.recurringNewCancel));
    await tester.pumpAndSettle();

    expect(_location(tester), recurringRoute);
    expect(find.byType(RecurringScreen), findsOneWidget);
    expect(_selectedIndex(tester), 3);
  });

  testWidgets('«Marcar pagado» opens «Confirmar pago» over the bar, and '
      'confirming moves the card to Pagados', (tester) async {
    final container = await _pumpApp(tester);
    await tester.runAsync(() async {
      final home =
          (await container
                  .read(categoryRepositoryProvider)
                  .watchCategories(EntryKind.expense)
                  .first)
              .first;
      await container
          .read(recurringRepositoryProvider)
          .create(
            RecurringItemInput(
              name: 'Arriendo',
              amount: const Money(1250000),
              categoryId: home.id,
              dayOfMonth: 1,
              startMonth: LocalDate.today().yearMonth,
            ),
          );
    });
    await tester.tap(_tabLabel(_l10n.shellNavRecurring));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_l10n.recurringMarkPaid));
    await tester.pumpAndSettle();

    expect(find.byType(RecurringPaySheet), findsOneWidget);
    // Above the shell: the sheet is not covered by the bar.
    expect(find.text(_l10n.recurringPayConfirm).hitTestable(), findsOneWidget);

    await tester.tap(find.text(_l10n.recurringPayConfirm));
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(
      tester
          .widget<MonniCountTabs>(find.byType(MonniCountTabs))
          .tabs
          .last
          .count,
      1,
    );
  });

  testWidgets('Inicio shows the next fixed payment; a tap pays it, «Todo al '
      'día» follows and «Ver todos» opens Gastos fijos with it in Pagados', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    await tester.runAsync(() async {
      final home =
          (await container
                  .read(categoryRepositoryProvider)
                  .watchCategories(EntryKind.expense)
                  .first)
              .first;
      await container
          .read(recurringRepositoryProvider)
          .create(
            RecurringItemInput(
              name: 'Arriendo',
              amount: const Money(1250000),
              categoryId: home.id,
              dayOfMonth: 1,
              startMonth: LocalDate.today().yearMonth,
            ),
          );
    });
    Future<void> settle() async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    await settle();
    expect(_location(tester), homeRoute);
    expect(find.text(_l10n.homeUpcomingTitle), findsOneWidget);
    expect(find.byType(MonniBillCard), findsOneWidget);

    await tester.tap(find.text('Arriendo'));
    await tester.pumpAndSettle();
    expect(find.byType(RecurringPaySheet), findsOneWidget);
    expect(find.text(_l10n.recurringPayConfirm).hitTestable(), findsOneWidget);

    await tester.tap(find.text(_l10n.recurringPayConfirm));
    await settle();
    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(find.byType(MonniBillCard), findsNothing);
    expect(find.text(_l10n.recurringAllPaidTitle), findsOneWidget);

    await tester.tap(find.text(_l10n.homeSeeAll).first);
    await settle();
    expect(_location(tester), recurringRoute);
    expect(_selectedIndex(tester), 3);
    expect(
      tester
          .widget<MonniCountTabs>(find.byType(MonniCountTabs))
          .tabs
          .last
          .count,
      1,
    );
  });

  testWidgets('a fixed expense made in the form shows on Gastos fijos; '
      'its card opens /recurring/<id>/edit, where it is deleted', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    final home = (await tester.runAsync(
      () => container
          .read(categoryRepositoryProvider)
          .watchCategories(EntryKind.expense)
          .first,
    ))!.first;
    await tester.tap(_tabLabel(_l10n.shellNavRecurring));
    await settle();
    await tester.tap(find.text(_l10n.recurringEmptyAction));
    await settle();

    Finder field(String label) => find.descendant(
      of: find.widgetWithText(MonniFormInputRow, label),
      matching: find.byType(TextField),
    );
    await tester.enterText(field(_l10n.recurringFormNameLabel), 'Arriendo');
    await tester.enterText(field(_l10n.recurringFormAmountLabel), '1250000');
    await tester.enterText(field(_l10n.recurringFormDayLabel), '28');
    await tester.tap(find.text(_l10n.recurringFormCategoryPlaceholder));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(MonniCategoryOption),
        matching: find.text(home.name),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.recurringFormSaveNew));
    await settle();

    expect(_location(tester), recurringRoute);
    expect(find.text('Arriendo'), findsOneWidget);
    final item = (await tester.runAsync(
      () => container.read(recurringRepositoryProvider).watchAll().first,
    ))!.single;

    await tester.tap(find.text('Arriendo'));
    await settle();

    expect(_location(tester), recurringEditRoute(item.id));
    expect(find.text(_l10n.recurringEditTitle), findsOneWidget);
    expect(find.byType(MonniBottomNav).hitTestable(), findsNothing);

    await tester.tap(find.text(_l10n.recurringFormDelete));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.recurringDeleteConfirm));
    await settle();

    expect(_location(tester), recurringRoute);
    expect(find.text('Arriendo'), findsNothing);
    expect(find.text(_l10n.recurringEmptyTitle), findsOneWidget);
  });

  testWidgets('saving a limit returns to Presupuesto with it', (tester) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavBudget));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_l10n.budgetEmptyAction));
    // The edit screen loads the categories and limits from the database.
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(MonniLimitRow).first,
        matching: find.byType(TextField),
      ),
      '650000',
    );
    await tester.pump();
    await tester.tap(find.byType(MonniPrimaryButton));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(_location(tester), budgetRoute);
    expect(find.byType(MonniBudgetRow), findsOneWidget);
    expect(
      tester
          .widget<MonniBudgetSummaryCard>(find.byType(MonniBudgetSummaryCard))
          .limit,
      const MoneyFormat().format(const Money(650000)),
    );
  });

  testWidgets('"+" is labelled from the ARB', (tester) async {
    await _pumpApp(tester);

    expect(
      tester.widget<MonniBottomNav>(find.byType(MonniBottomNav)).addLabel,
      _l10n.shellAddButtonLabel,
    );
    expect(find.bySemanticsLabel(_l10n.shellAddButtonLabel), findsOneWidget);
  });

  testWidgets('the app uses Spanish and the ARB title', (tester) async {
    await _pumpApp(tester);

    final context = tester.element(find.byType(HomeScreen));
    expect(Localizations.localeOf(context), const Locale('es'));
    expect(tester.widget<Title>(find.byType(Title)).title, _l10n.appTitle);
  });
}
