import 'package:app/main.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// The real Spanish strings, read from the ARB through the generated class.
final _l10n = lookupAppLocalizations(const Locale('es'));

/// Tab label, screen type, screen title and route, left to right.
final _tabs = [
  (_l10n.shellNavHome, HomeScreen, _l10n.homeScreenTitle, homeRoute),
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

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const ProviderScope(child: MonniApp()));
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

  testWidgets('"+" opens /transactions/new and back returns', (tester) async {
    await _pumpApp(tester);
    await tester.tap(_tabLabel(_l10n.shellNavBudget));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MonniAddButton));
    await tester.pumpAndSettle();

    expect(_location(tester), newTransactionRoute);
    expect(find.byType(NewTransactionScreen), findsOneWidget);
    expect(find.text(_l10n.transactionsNewScreenTitle), findsOneWidget);
    expect(find.byType(MonniBottomNav), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(_location(tester), budgetRoute);
    expect(find.byType(BudgetScreen), findsOneWidget);
    expect(_selectedIndex(tester), 2);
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
