import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// Builds the heading of the latest movements; `hasMovements` says whether
/// there is anything below it.
typedef LatestMovementsHeader = Widget Function({required bool hasMovements});

/// Builds the «Próximos pagos fijos» section under the given heading. The
/// section draws nothing, heading included, when no fixed expense applies
/// this month.
typedef UpcomingPaymentsSection = Widget Function(Widget Function() header);

/// «Inicio»: the current month's available with its change against the
/// previous month, the income and expense tiles, the next fixed payments
/// and the latest movements (Figma frame 10:86, the card states in 39:682
/// and the fixed payments in 52:1436).
///
/// There is no bell: the MVP has no notifications.
class HomeScreen extends StatefulWidget {
  /// Creates the screen.
  const HomeScreen({
    required this.overview,
    required this.latestMovements,
    required this.upcomingPayments,
    required this.onOpenRoute,
    this.today,
    super.key,
  });

  /// Watches the month's summary and its change.
  final WatchMonthOverview overview;

  /// Builds the latest movements under the given heading. `app` builds it
  /// with `LatestMovements`, which knows the categories; Inicio does not.
  final Widget Function(LatestMovementsHeader header) latestMovements;

  /// Builds the next fixed payments under the given heading. `app` builds
  /// it with `UpcomingRecurring`, which knows the fixed expenses, their
  /// categories and «Confirmar pago»; Inicio does not.
  final UpcomingPaymentsSection upcomingPayments;

  /// Opens a route by its path, e.g. `/transactions`.
  final void Function(String route) onOpenRoute;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const MoneyFormat _money = MoneyFormat();
  static const PercentFormat _percent = PercentFormat();

  late LocalDate _today = _readToday();
  MonthOverview? _overview;
  StreamSubscription<MonthOverview>? _subscription;
  bool _failed = false;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overview != widget.overview) _listen();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The app may have slept into a new day or month.
    final today = _readToday();
    if (today == _today) return;
    final monthChanged = today.yearMonth != _today.yearMonth;
    setState(() => _today = today);
    if (monthChanged) _listen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _listen() {
    unawaited(_subscription?.cancel());
    _overview = null;
    _subscription = widget
        .overview(_today.yearMonth)
        .listen(
          (overview) => setState(() => _overview = overview),
          onError: (Object _) => setState(() => _failed = true),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The bar and the "+" float over the body (the shell extends it).
    final bottom = MediaQuery.paddingOf(context).bottom;
    final overview = _overview;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, 28, 22, bottom + 40),
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 28),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MonniBrandMark(name: l10n.appTitle),
              ),
            ),
            if (_failed)
              Text(
                l10n.homeLoadError,
                textAlign: TextAlign.center,
                style: MonniTypography.bodyLg.copyWith(
                  color: MonniColors.of(context).text.secondary,
                ),
              )
            else if (overview != null) ...[
              _summaryCard(overview, l10n),
              const SizedBox(height: 13),
              _tiles(overview.current, l10n),
            ],
            // The 28 px above the heading come with it: without fixed
            // expenses the section leaves no gap.
            widget.upcomingPayments(
              () => Padding(
                padding: const EdgeInsets.only(top: 28),
                child: MonniSectionTitle(
                  title: l10n.homeUpcomingTitle,
                  actionLabel: l10n.homeSeeAll,
                  onAction: () => widget.onOpenRoute(recurringRoute),
                ),
              ),
            ),
            const SizedBox(height: 28),
            widget.latestMovements(
              ({required hasMovements}) => MonniSectionTitle(
                title: l10n.homeLatestTitle,
                actionLabel: hasMovements ? l10n.homeSeeAll : null,
                onAction: hasMovements
                    ? () => widget.onOpenRoute(transactionsRoute)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(MonthOverview overview, AppLocalizations l10n) {
    final available = overview.current.available;
    final (label, direction, semantic) = _change(overview.change, l10n);
    return MonniSummaryCard(
      label: l10n.homeAvailableLabel,
      amount: available.isNegative
          ? _money.formatSigned(available)
          : _money.format(available),
      tone: available.isNegative
          ? MonniSummaryTone.negative
          : MonniSummaryTone.positive,
      deltaLabel: label,
      deltaDirection: direction,
      deltaCaption: label == null
          ? l10n.homeNoPreviousMonth
          : l10n.homeChangeCaption,
      deltaSemanticLabel: semantic,
    );
  }

  /// Pill text, direction and what screen readers say; no pill without a
  /// previous month.
  (String?, MonniDeltaDirection, String?) _change(
    AvailableChange change,
    AppLocalizations l10n,
  ) {
    final (String? label, ChangeDirection direction) = switch (change) {
      NoPreviousMonth() => (null, ChangeDirection.flat),
      ChangeFromZero(:final difference, :final direction) => (
        _money.format(difference.isNegative ? -difference : difference),
        direction,
      ),
      PercentChange(:final tenthsOfPercent, :final direction) => (
        _percent.tenths(
          tenthsOfPercent,
          changed: direction != ChangeDirection.flat,
        ),
        direction,
      ),
    };
    if (label == null) return (null, MonniDeltaDirection.flat, null);
    return switch (direction) {
      ChangeDirection.up => (
        label,
        MonniDeltaDirection.up,
        l10n.homeChangeUp(label),
      ),
      ChangeDirection.down => (
        label,
        MonniDeltaDirection.down,
        l10n.homeChangeDown(label),
      ),
      ChangeDirection.flat => (
        label,
        MonniDeltaDirection.flat,
        l10n.homeChangeFlat,
      ),
    };
  }

  Widget _tiles(MonthSummary summary, AppLocalizations l10n) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: MonniStatTile(
          label: l10n.homeIncomeLabel,
          value: _money.format(summary.income),
          tone: MonniStatTone.income,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: MonniStatTile(
          label: l10n.homeExpensesLabel,
          value: _money.format(summary.expenses),
          tone: MonniStatTone.expense,
        ),
      ),
    ],
  );
}
