import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/src/domain/budget_overview.dart';
import 'package:monni_budget/src/domain/budget_status.dart';
import 'package:monni_budget/src/domain/budget_usage.dart';
import 'package:monni_budget/src/domain/watch_budget_overview.dart';
import 'package:monni_budget/src/ui/budget_routes.dart';
import 'package:monni_categories/monni_categories.dart';

/// «Presupuesto»: the current month's budget (Figma 11:399 and the states
/// in 47:869): the summary card, the alerts, the categories with their
/// limits and the spending without one.
///
/// Opening a month without limits copies the latest earlier budget once
/// (the overview use case does it). The screen reads only what it
/// receives; `app` decides where routes go.
class BudgetScreen extends StatefulWidget {
  /// Creates the screen.
  const BudgetScreen({
    required this.overview,
    required this.categories,
    required this.onOpenRoute,
    this.today,
    super.key,
  });

  /// Watches the month's budget.
  final WatchBudgetOverview overview;

  /// Names and icons of the expense categories, archived ones included.
  final CategoryRepository categories;

  /// Opens a route by its path, e.g. `/budget/edit`.
  final void Function(String route) onOpenRoute;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen>
    with WidgetsBindingObserver {
  static const MoneyFormat _money = MoneyFormat();

  late LocalDate _today = _readToday();
  BudgetOverview? _overview;
  Map<String, Category> _categories = const {};
  bool _failed = false;
  StreamSubscription<BudgetOverview>? _overviewSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;

  YearMonth get _month => _today.yearMonth;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenToOverview();
    _listenToCategories();
  }

  @override
  void didUpdateWidget(BudgetScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overview != widget.overview) _listenToOverview();
    if (oldWidget.categories != widget.categories) _listenToCategories();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The app may have slept into a new month: show it (and copy into it).
    final today = _readToday();
    if (today == _today) return;
    final monthChanged = today.yearMonth != _month;
    setState(() => _today = today);
    if (monthChanged) _listenToOverview();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_overviewSubscription?.cancel());
    unawaited(_categoriesSubscription?.cancel());
    super.dispose();
  }

  void _listenToOverview() {
    unawaited(_overviewSubscription?.cancel());
    _overview = null;
    _overviewSubscription = widget
        .overview(_month, _today)
        .listen(
          (overview) => setState(() => _overview = overview),
          onError: _onError,
        );
  }

  void _listenToCategories() {
    unawaited(_categoriesSubscription?.cancel());
    _categoriesSubscription = widget.categories
        .watchCategories(EntryKind.expense, includeArchived: true)
        .listen(
          (list) => setState(
            () => _categories = {
              for (final category in list) category.id: category,
            },
          ),
          onError: _onError,
        );
  }

  void _onError(Object error) => setState(() => _failed = true);

  void _openEdit() => widget.onOpenRoute(budgetEditRoute);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The bar and the "+" float over the body (the shell extends it).
    final bottom = MediaQuery.paddingOf(context).bottom;
    final month = l10n.budgetMonthOverline(DateTime(_month.year, _month.month));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, 28, 22, bottom + 40),
          children: [
            MonniPageHeader(
              overline: _capitalized(month),
              title: l10n.budgetScreenTitle,
            ),
            ..._body(context, l10n),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n) {
    if (_failed) {
      return [
        Text(
          l10n.budgetLoadError,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(
            color: MonniColors.of(context).text.secondary,
          ),
        ),
      ];
    }
    final overview = _overview;
    // Nothing until the first overview, so the empty state never flashes.
    if (overview == null) return const [];
    if (overview.state == BudgetOverviewState.noBudget) {
      return [
        MonniEmptyState(
          glyph: MonniIconGlyph.chart,
          title: l10n.budgetEmptyTitle,
          description: l10n.budgetEmptyDescription,
          actionLabel: l10n.budgetEmptyAction,
          onAction: _openEdit,
          actionStyle: MonniEmptyStateAction.primary,
        ),
      ];
    }
    final copiedFrom = overview.copiedFrom;
    return [
      _summaryCard(overview, l10n),
      if (copiedFrom != null) ...[
        const SizedBox(height: 12),
        MonniNotice(
          title: l10n.budgetCopiedTitle(
            DateTime(copiedFrom.year, copiedFrom.month),
          ),
          description: l10n.budgetCopiedDescription,
        ),
      ],
      for (final alert in overview.alerts) ...[
        const SizedBox(height: 8),
        _alert(alert, l10n),
      ],
      const SizedBox(height: 27),
      MonniSectionTitle(
        title: l10n.budgetByCategoryTitle,
        actionLabel: l10n.budgetEdit,
        onAction: _openEdit,
      ),
      const SizedBox(height: 14),
      ..._rows(overview, l10n),
    ];
  }

  Widget _summaryCard(BudgetOverview overview, AppLocalizations l10n) {
    final summary = overview.summary;
    final available = summary.available;
    final percent = '${summary.displayPercent}';
    return MonniBudgetSummaryCard(
      availableLabel: l10n.budgetAvailableLabel,
      available: available.isNegative
          ? _money.formatSigned(available)
          : _money.format(available),
      availableTone: available.isNegative
          ? MonniSummaryTone.negative
          : MonniSummaryTone.positive,
      spentLabel: l10n.budgetSpentLabel,
      spent: _money.format(summary.spent),
      limitLabel: l10n.budgetLimitLabel,
      limit: _money.format(summary.limit),
      progress: _share(summary.spent, summary.limit),
      percentLabel: percent,
      percentSuffix: l10n.budgetPercentSuffix,
      donutTone: switch (summary.status) {
        BudgetStatus.nearLimit => MonniDonutTone.near,
        BudgetStatus.exceeded => MonniDonutTone.over,
        _ => MonniDonutTone.normal,
      },
      donutSemanticLabel: l10n.budgetDonutSemantic(percent),
    );
  }

  /// Coral with the amount over, or yellow with the share used («llegó a
  /// su tope» right at 100 %). Screen readers hear a prefix that tells it
  /// is an alert.
  Widget _alert(BudgetUsage usage, AppLocalizations l10n) {
    final name = _nameOf(usage.categoryId, l10n);
    if (usage.status == BudgetStatus.exceeded) {
      final message = l10n.budgetAlertExceeded(
        name,
        _money.format(usage.overBy),
      );
      return MonniBudgetAlert(
        level: MonniBudgetAlertLevel.exceeded,
        message: message,
        semanticLabel: l10n.budgetAlertExceededSemantic(message),
      );
    }
    final message = usage.spent == usage.limit
        ? l10n.budgetAlertAtLimit(name)
        : l10n.budgetAlertNear(name, _percent(usage, l10n));
    return MonniBudgetAlert(
      level: MonniBudgetAlertLevel.near,
      message: message,
      semanticLabel: l10n.budgetAlertNearSemantic(message),
    );
  }

  List<Widget> _rows(BudgetOverview overview, AppLocalizations l10n) {
    final total = overview.categories.length + overview.unlimited.length;
    var index = 0;
    bool isLast() => ++index == total;
    return [
      for (final usage in overview.categories)
        _limitedRow(usage, l10n, showDivider: !isLast()),
      for (final spending in overview.unlimited)
        _unlimitedRow(spending, l10n, showDivider: !isLast()),
      if (overview.unlimited.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            l10n.budgetNoLimitNote,
            style: MonniTypography.captionSm.copyWith(
              color: MonniColors.of(context).text.secondary,
            ),
          ),
        ),
    ];
  }

  Widget _limitedRow(
    BudgetUsage usage,
    AppLocalizations l10n, {
    required bool showDivider,
  }) {
    final category = _categories[usage.categoryId];
    final icon = category?.icon ?? CategoryIcon.receipt;
    final exceeded = usage.status == BudgetStatus.exceeded;
    return MonniBudgetRow(
      name: _nameOf(usage.categoryId, l10n),
      glyph: icon.glyph,
      tone: icon.tone,
      status: switch (usage.status) {
        BudgetStatus.normal => MonniBudgetStatus.normal,
        BudgetStatus.nearLimit => MonniBudgetStatus.nearLimit,
        BudgetStatus.exceeded => MonniBudgetStatus.exceeded,
      },
      // Figma 47:1137 says «Excedido» instead of the percentage.
      percentLabel: exceeded ? l10n.budgetRowExceeded : _percent(usage, l10n),
      progress: _share(usage.spent, usage.limit),
      spentLabel: _money.format(usage.spent),
      limitLabel: l10n.budgetRowLimit(_money.format(usage.limit)),
      showDivider: showDivider,
    );
  }

  Widget _unlimitedRow(
    UnlimitedSpending spending,
    AppLocalizations l10n, {
    required bool showDivider,
  }) {
    final icon = _categories[spending.categoryId]?.icon ?? CategoryIcon.receipt;
    return MonniBudgetRow(
      name: _nameOf(spending.categoryId, l10n),
      glyph: icon.glyph,
      tone: icon.tone,
      status: MonniBudgetStatus.noLimit,
      spentLabel: _money.format(spending.spent),
      limitLabel: l10n.budgetRowNoLimit,
      showDivider: showDivider,
    );
  }

  String _nameOf(String categoryId, AppLocalizations l10n) =>
      _categories[categoryId]?.name ?? l10n.budgetUncategorized;

  /// «70%»: the whole percentage the domain decided, with its sign.
  String _percent(BudgetUsage usage, AppLocalizations l10n) =>
      '${usage.displayPercent}${l10n.budgetPercentSuffix}';

  /// How full a bar or ring is drawn. Only for painting: the status and
  /// the numbers come from the domain, in whole pesos.
  static double _share(Money spent, Money limit) =>
      limit.isPositive ? spent.pesos / limit.pesos : 0;

  /// «noviembre 2026» → «Noviembre 2026».
  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
