import 'dart:async';

import 'package:app/src/budget/budget_providers.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/first_use/first_use_providers.dart';
import 'package:app/src/home/home_providers.dart';
import 'package:app/src/monni_shell.dart';
import 'package:app/src/recurring/recurring_providers.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_home/monni_home.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_settings/monni_settings.dart';
import 'package:monni_transactions/monni_transactions.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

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
/// ├── /recurring
/// ├── /transactions/new   pushed over the current tab; the bar stays and
/// │                       marks "Movimientos" (Figma "Registrar")
/// └── /transactions/:id/edit  the same, for «Editar» (a tapped movement)
/// /budget/edit            full screen over the shell, no bar (Figma
///                         «Editar topes»)
/// /recurring/new          full screen over the shell, no bar («Nuevo
///                         gasto fijo»)
/// /recurring/:id/edit     the same, for «Editar gasto fijo»
/// /welcome                first-use steps, no bar; every route leads here
///                         until they are finished, and never again after
/// ```
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: homeRoute,
    // Screen changes become breadcrumbs and traces in Sentry.
    observers: [SentryNavigatorObserver()],
    // `read`, not `watch`: a new value must not build a new router.
    redirect: (context, state) {
      final seen = ref.read(firstUseSeenProvider);
      final atFirstUse = state.uri.path == firstUseRoute;
      if (!seen && !atFirstUse) return firstUseRoute;
      if (seen && atFirstUse) return homeRoute;
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            MonniShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: homeRoute,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => HomeScreen(
                overview: ref.watch(watchMonthOverviewProvider),
                onOpenRoute: context.go,
                latestMovements: (header) => LatestMovements(
                  transactions: ref.watch(transactionRepositoryProvider),
                  categories: ref.watch(categoryRepositoryProvider),
                  header: header,
                  onOpenRoute: (route) => unawaited(context.push(route)),
                  today: ref.watch(todayProvider),
                ),
                upcomingPayments: (header) => UpcomingRecurring(
                  watchMonth: ref.watch(watchRecurringMonthProvider),
                  categories: ref.watch(categoryRepositoryProvider),
                  markPaid: ref.watch(markRecurringPaidProvider),
                  header: header,
                  today: ref.watch(todayProvider),
                ),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
          GoRoute(
            path: transactionsRoute,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => TransactionsScreen(
                transactions: ref.watch(transactionRepositoryProvider),
                categories: ref.watch(categoryRepositoryProvider),
                onOpenRoute: (route) => unawaited(context.push(route)),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
          GoRoute(
            path: budgetRoute,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => BudgetScreen(
                overview: ref.watch(watchBudgetOverviewProvider),
                categories: ref.watch(categoryRepositoryProvider),
                onOpenRoute: (route) => unawaited(context.push(route)),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
          GoRoute(
            path: recurringRoute,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => RecurringScreen(
                watchMonth: ref.watch(watchRecurringMonthProvider),
                categories: ref.watch(categoryRepositoryProvider),
                markPaid: ref.watch(markRecurringPaidProvider),
                undo: ref.watch(undoRecurringPaymentProvider),
                onOpenRoute: (route) => unawaited(context.push(route)),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
          GoRoute(
            path: newTransactionRoute,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => TransactionFormScreen(
                transactions: ref.watch(transactionRepositoryProvider),
                categories: ref.watch(categoryRepositoryProvider),
                onDone: () => _closeNewTransaction(context),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
          // Inside the shell, like «Registrar» (Figma 53:1660 keeps the
          // bottom nav, with Movimientos selected).
          GoRoute(
            path: transactionEditPath,
            builder: (context, state) => Consumer(
              builder: (context, ref, _) => TransactionFormScreen(
                // A new id is a new screen: its state is not reused.
                key: ValueKey(state.pathParameters['id']),
                transactionId: state.pathParameters['id'],
                transactions: ref.watch(transactionRepositoryProvider),
                categories: ref.watch(categoryRepositoryProvider),
                undoPayment: ref.watch(undoRecurringPaymentProvider).call,
                onDone: () => _back(context, to: transactionsRoute),
                today: ref.watch(todayProvider),
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: firstUseRoute,
        builder: (context, state) => FirstUseScreen(
          onFinished: () {
            unawaited(ref.read(firstUseSeenProvider.notifier).finish());
            // `go` leaves nothing to come back to.
            context.go(homeRoute);
          },
        ),
      ),
      // Full screen, over the shell, like «Editar topes»: a half-filled
      // form does not share the screen with the tabs.
      GoRoute(
        path: recurringNewRoute,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) => RecurringFormScreen(
            recurring: ref.watch(recurringRepositoryProvider),
            categories: ref.watch(categoryRepositoryProvider),
            today: ref.watch(todayProvider),
            onDone: () => _back(context, to: recurringRoute),
          ),
        ),
      ),
      GoRoute(
        path: recurringEditPath,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) => RecurringFormScreen(
            itemId: state.pathParameters['id'],
            recurring: ref.watch(recurringRepositoryProvider),
            categories: ref.watch(categoryRepositoryProvider),
            today: ref.watch(todayProvider),
            onDone: () => _back(context, to: recurringRoute),
          ),
        ),
      ),
      // Full screen, over the shell: Figma 47:1292 has no bottom nav, and
      // nobody jumps to another tab with half-edited limits.
      GoRoute(
        path: budgetEditRoute,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) => BudgetEditScreen(
            budgets: ref.watch(budgetRepositoryProvider),
            categories: ref.watch(categoryRepositoryProvider),
            today: ref.watch(todayProvider),
            onDone: () => _back(context, to: budgetRoute),
          ),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// After saving, back to where the user pressed "+"; with nothing to go
/// back to (a deep link), to the transactions tab.
void _closeNewTransaction(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(transactionsRoute);
  }
}

/// Back to where the user came from; with nothing to go back to (a deep
/// link), to [to].
void _back(BuildContext context, {required String to}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(to);
  }
}
