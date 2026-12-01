import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/day_group.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_filter.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';
import 'package:monni_transactions/src/ui/movements/category_index.dart';
import 'package:monni_transactions/src/ui/movements/day_label.dart';
import 'package:monni_transactions/src/ui/movements/movement_row.dart';
import 'package:monni_transactions/src/ui/movements/movement_row_text.dart';

/// «Movimientos»: the current month's movements grouped by day, with a
/// kind filter and the month's balance (Figma frame 10:245 and the
/// «Movimientos · estados» section 43:685).
///
/// It talks to the repositories it receives, never to the database. The
/// balance is always the whole month; the filter only changes the list.
class TransactionsScreen extends StatefulWidget {
  /// Creates the screen.
  const TransactionsScreen({
    required this.transactions,
    required this.categories,
    this.today,
    super.key,
  });

  /// Reads the month's movements and summary.
  final TransactionRepository transactions;

  /// Names and icons of the categories, archived ones included.
  final CategoryRepository categories;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with WidgetsBindingObserver {
  static const MoneyFormat _money = MoneyFormat();

  late LocalDate _today = _readToday();
  TransactionFilter _filter = TransactionFilter.all;

  List<DayGroup>? _groups;
  MonthSummary? _summary;
  CategoryIndex? _categories;
  Map<String, Category> _expenseCategories = const {};
  Map<String, Category> _incomeCategories = const {};
  bool _failed = false;

  StreamSubscription<List<DayGroup>>? _groupsSubscription;
  StreamSubscription<MonthSummary>? _summarySubscription;
  StreamSubscription<List<Category>>? _expenseSubscription;
  StreamSubscription<List<Category>>? _incomeSubscription;

  YearMonth get _month => _today.yearMonth;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenToMonth();
    _listenToCategories();
  }

  @override
  void didUpdateWidget(TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transactions != widget.transactions) _listenToMonth();
    if (oldWidget.categories != widget.categories) _listenToCategories();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The app may have slept past midnight: «Hoy» and the month move on.
    final today = _readToday();
    if (today == _today) return;
    final monthChanged = today.yearMonth != _month;
    setState(() => _today = today);
    if (monthChanged) _listenToMonth();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_groupsSubscription?.cancel());
    unawaited(_summarySubscription?.cancel());
    _categories?.dispose();
    unawaited(_expenseSubscription?.cancel());
    unawaited(_incomeSubscription?.cancel());
    super.dispose();
  }

  void _listenToMonth() {
    unawaited(_summarySubscription?.cancel());
    _summary = null;
    _summarySubscription = widget.transactions
        .watchMonthSummary(_month)
        .listen(
          (summary) => setState(() => _summary = summary),
          onError: _onError,
        );
    _listenToGroups(clear: true);
  }

  /// Keeps the previous groups until the new ones arrive, unless [clear].
  void _listenToGroups({bool clear = false}) {
    unawaited(_groupsSubscription?.cancel());
    if (clear) _groups = null;
    _groupsSubscription = widget.transactions
        .watchMonthByDay(_month, filter: _filter)
        .listen(
          (groups) => setState(() => _groups = groups),
          onError: _onError,
        );
  }

  void _listenToCategories() {
    _categories?.dispose();
    _categories = CategoryIndex(
      widget.categories,
      onChange: () => setState(() {}),
      onError: _onError,
    );
    Map<String, Category> byId(List<Category> list) => {
      for (final category in list) category.id: category,
    };
    unawaited(_expenseSubscription?.cancel());
    unawaited(_incomeSubscription?.cancel());
    _expenseSubscription = widget.categories
        .watchCategories(EntryKind.expense, includeArchived: true)
        .listen(
          (list) => setState(() => _expenseCategories = byId(list)),
          onError: _onError,
        );
    _incomeSubscription = widget.categories
        .watchCategories(EntryKind.income, includeArchived: true)
        .listen(
          (list) => setState(() => _incomeCategories = byId(list)),
          onError: _onError,
        );
  }

  void _onError(Object error) => setState(() => _failed = true);

  void _setFilter(TransactionFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    _listenToGroups();
  }

  Category? _categoryOf(Transaction transaction) => switch (transaction.kind) {
    EntryKind.expense => _expenseCategories,
    EntryKind.income => _incomeCategories,
  }[transaction.categoryId];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The bar and the "+" float over the body (the shell extends it).
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, 28, 22, bottom + 40),
          children: [_header(l10n), _filters(l10n), ..._body(context, l10n)],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l10n) {
    final month = l10n.transactionsMonthOverline(
      DateTime(_month.year, _month.month),
    );
    final summary = _summary;
    final available = summary?.available;
    return MonniPageHeader(
      overline: _capitalized(month),
      title: l10n.transactionsScreenTitle,
      trailingLabel: summary == null ? null : l10n.transactionsBalanceLabel,
      trailingValue: available == null
          ? null
          : available.isNegative
          ? _money.formatSigned(available)
          : _money.format(available),
      trailingTone: available == null || available.isZero
          ? MonniValueTone.zero
          : available.isNegative
          ? MonniValueTone.negative
          : MonniValueTone.positive,
    );
  }

  Widget _filters(AppLocalizations l10n) {
    MonniFilterChip chip(
      TransactionFilter filter,
      String label,
      MonniFilterChipTone tone,
    ) => MonniFilterChip(
      label: label,
      selected: _filter == filter,
      tone: tone,
      onTap: () => _setFilter(filter),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      // Wraps to a second line with a large font instead of overflowing.
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          chip(
            TransactionFilter.all,
            l10n.transactionsFilterAll,
            MonniFilterChipTone.neutral,
          ),
          chip(
            TransactionFilter.expenses,
            l10n.transactionsFilterExpenses,
            MonniFilterChipTone.expense,
          ),
          chip(
            TransactionFilter.incomes,
            l10n.transactionsFilterIncomes,
            MonniFilterChipTone.income,
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n) {
    if (_failed) {
      return [
        Text(
          l10n.transactionsLoadError,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(
            color: MonniColors.of(context).text.secondary,
          ),
        ),
      ];
    }
    final summary = _summary;
    final groups = _groups;
    // Nothing until both arrive, so the empty state never flashes.
    if (summary == null || groups == null) return const [];
    final monthDate = DateTime(_month.year, _month.month);
    if (summary == MonthSummary.empty) {
      return [
        MonniEmptyState(
          title: l10n.transactionsEmptyMonthTitle,
          description: l10n.transactionsEmptyMonthDescription,
        ),
      ];
    }
    if (groups.isEmpty) {
      final showAll = l10n.transactionsEmptyShowAll;
      void onShowAll() => _setFilter(TransactionFilter.all);
      return [
        switch (_filter) {
          TransactionFilter.incomes => MonniEmptyState(
            title: l10n.transactionsEmptyIncomesTitle(monthDate),
            description: l10n.transactionsEmptyIncomesDescription,
            actionLabel: showAll,
            onAction: onShowAll,
          ),
          // «Todos» with an empty list and a non-empty summary cannot
          // happen; the expenses copy is the closest fallback.
          _ => MonniEmptyState(
            title: l10n.transactionsEmptyExpensesTitle(monthDate),
            description: l10n.transactionsEmptyExpensesDescription,
            actionLabel: showAll,
            onAction: onShowAll,
          ),
        },
      ];
    }
    return [
      for (final (index, group) in groups.indexed) ...[
        if (index > 0) const SizedBox(height: 22),
        _dayGroup(group, l10n),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 25, bottom: 3),
        child: MonniInlineHint(
          before: l10n.transactionsHelpBefore,
          highlight: l10n.transactionsHelpHighlight,
          after: l10n.transactionsHelpAfter,
        ),
      ),
    ];
  }

  Widget _dayGroup(DayGroup group, AppLocalizations l10n) {
    final net = group.net;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonniDayHeader(
          label: dayLabel(group.date, _today, l10n),
          total: _money.formatSigned(net),
          tone: net.isZero
              ? MonniDayTotalTone.zero
              : net.isNegative
              ? MonniDayTotalTone.negative
              : MonniDayTotalTone.positive,
        ),
        MonniListCard(
          rows: [
            for (final transaction in group.transactions)
              _row(transaction, l10n),
          ],
        ),
      ],
    );
  }

  Widget _row(Transaction transaction, AppLocalizations l10n) {
    final category = _categoryOf(transaction);
    final text = movementRowText(transaction, category, l10n);
    final icon = category?.icon ?? CategoryIcon.receipt;
    final isIncome = transaction.kind == EntryKind.income;
    return MonniMovementRow(
      title: text.title,
      subtitle: text.subtitle,
      amount: _money.formatSigned(
        isIncome ? transaction.amount : -transaction.amount,
      ),
      glyph: icon.glyph,
      tone: icon.tone,
      amountTone: isIncome ? MonniAmountTone.income : MonniAmountTone.expense,
      spacing: MonniMovementRowSpacing.card,
    );
  }

  Widget _header(AppLocalizations l10n) {
    final month = l10n.transactionsMonthOverline(
      DateTime(_month.year, _month.month),
    );
    final summary = _summary;
    final available = summary?.available;
    return MonniPageHeader(
      overline: _capitalized(month),
      title: l10n.transactionsScreenTitle,
      trailingLabel: summary == null ? null : l10n.transactionsBalanceLabel,
      trailingValue: available == null
          ? null
          : available.isNegative
          ? _money.formatSigned(available)
          : _money.format(available),
      trailingTone: available == null || available.isZero
          ? MonniValueTone.zero
          : available.isNegative
          ? MonniValueTone.negative
          : MonniValueTone.positive,
    );
  }

  Widget _filters(AppLocalizations l10n) {
    MonniFilterChip chip(
      TransactionFilter filter,
      String label,
      MonniFilterChipTone tone,
    ) => MonniFilterChip(
      label: label,
      selected: _filter == filter,
      tone: tone,
      onTap: () => _setFilter(filter),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      // Wraps to a second line with a large font instead of overflowing.
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          chip(
            TransactionFilter.all,
            l10n.transactionsFilterAll,
            MonniFilterChipTone.neutral,
          ),
          chip(
            TransactionFilter.expenses,
            l10n.transactionsFilterExpenses,
            MonniFilterChipTone.expense,
          ),
          chip(
            TransactionFilter.incomes,
            l10n.transactionsFilterIncomes,
            MonniFilterChipTone.income,
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n) {
    if (_failed) {
      return [
        Text(
          l10n.transactionsLoadError,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(
            color: MonniColors.of(context).text.secondary,
          ),
        ),
      ];
    }
    final summary = _summary;
    final groups = _groups;
    // Nothing until both arrive, so the empty state never flashes.
    if (summary == null || groups == null) return const [];
    final monthDate = DateTime(_month.year, _month.month);
    if (summary == MonthSummary.empty) {
      return [
        MonniEmptyState(
          title: l10n.transactionsEmptyMonthTitle,
          description: l10n.transactionsEmptyMonthDescription,
        ),
      ];
    }
    if (groups.isEmpty) {
      final showAll = l10n.transactionsEmptyShowAll;
      void onShowAll() => _setFilter(TransactionFilter.all);
      return [
        switch (_filter) {
          TransactionFilter.incomes => MonniEmptyState(
            title: l10n.transactionsEmptyIncomesTitle(monthDate),
            description: l10n.transactionsEmptyIncomesDescription,
            actionLabel: showAll,
            onAction: onShowAll,
          ),
          // «Todos» with an empty list and a non-empty summary cannot
          // happen; the expenses copy is the closest fallback.
          _ => MonniEmptyState(
            title: l10n.transactionsEmptyExpensesTitle(monthDate),
            description: l10n.transactionsEmptyExpensesDescription,
            actionLabel: showAll,
            onAction: onShowAll,
          ),
        },
      ];
    }
    return [
      for (final (index, group) in groups.indexed) ...[
        if (index > 0) const SizedBox(height: 22),
        _dayGroup(group, l10n),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 25, bottom: 3),
        child: MonniInlineHint(
          before: l10n.transactionsHelpBefore,
          highlight: l10n.transactionsHelpHighlight,
          after: l10n.transactionsHelpAfter,
        ),
      ),
    ];
  }

  Widget _dayGroup(DayGroup group, AppLocalizations l10n) {
    final net = group.net;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonniDayHeader(
          label: dayLabel(group.date, _today, l10n),
          total: _money.formatSigned(net),
          tone: net.isZero
              ? MonniDayTotalTone.zero
              : net.isNegative
              ? MonniDayTotalTone.negative
              : MonniDayTotalTone.positive,
        ),
        MonniListCard(
          rows: [
            for (final transaction in group.transactions)
              _row(transaction, l10n),
          ],
        ),
      ],
    );
  }

  Widget _row(Transaction transaction, AppLocalizations l10n) => movementRow(
    transaction,
    _categories?.of(transaction),
    l10n,
    spacing: MonniMovementRowSpacing.card,
  );

  /// «noviembre 2026» → «Noviembre 2026».
  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
