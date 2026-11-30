import 'package:app/src/monni_shell.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// A bottom nav tab: its route, its icon and its label from the ARB.
typedef ShellTab = ({
  String route,
  MonniIconGlyph icon,
  String Function(AppLocalizations l10n) label,
});

/// The four tabs, left to right.
final List<ShellTab> shellTabs = [
  (route: homeRoute, icon: MonniIconGlyph.home, label: (l) => l.shellNavHome),
  (
    route: transactionsRoute,
    icon: MonniIconGlyph.receipt,
    label: (l) => l.shellNavTransactions,
  ),
  (
    route: budgetRoute,
    icon: MonniIconGlyph.chart,
    label: (l) => l.shellNavBudget,
  ),
  (
    route: recurringRoute,
    icon: MonniIconGlyph.calendar,
    label: (l) => l.shellNavRecurring,
  ),
];

/// The app router. Navigation lives only in `app`.
///
/// ```
/// ShellRoute (MonniShell + MonniBottomNav)
/// ├── /home
/// ├── /transactions
/// ├── /budget
/// └── /recurring
/// /transactions/new   full screen, without the bottom nav
/// ```
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: homeRoute,
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            MonniShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: homeRoute,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: transactionsRoute,
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: budgetRoute,
            builder: (context, state) => const BudgetScreen(),
          ),
          GoRoute(
            path: recurringRoute,
            builder: (context, state) => const RecurringScreen(),
          ),
        ],
      ),
      GoRoute(
        path: newTransactionRoute,
        builder: (context, state) => const NewTransactionScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
