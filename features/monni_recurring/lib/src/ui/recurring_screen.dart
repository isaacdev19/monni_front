import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/src/domain/mark_recurring_paid.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_month_list.dart';
import 'package:monni_recurring/src/domain/undo_recurring_payment.dart';
import 'package:monni_recurring/src/domain/watch_recurring_month.dart';
import 'package:monni_recurring/src/ui/recurring_card.dart';
import 'package:monni_recurring/src/ui/recurring_pay_sheet.dart';
import 'package:monni_recurring/src/ui/recurring_routes.dart';
import 'package:monni_recurring/src/ui/recurring_text.dart';

/// «Gastos fijos»: the fixed expenses of the current month (Figma 12:426
/// and the states in 50:1261): tabs Pendientes and Pagados with their
/// counters, the summary, the cards and the empty states.
///
/// «Marcar pagado» opens «Confirmar pago» ([RecurringPaySheet]); a tap on
/// the rest of a card opens its edit route. The screen reads only what it
/// receives; `app` decides where routes go.
class RecurringScreen extends StatefulWidget {
  /// Creates the screen.
  const RecurringScreen({
    required this.watchMonth,
    required this.categories,
    required this.markPaid,
    required this.undo,
    required this.onOpenRoute,
    this.today,
    super.key,
  });

  /// Watches the list of a month.
  final WatchRecurringMonth watchMonth;

  /// Icons of the expense categories, archived ones included.
  final CategoryRepository categories;

  /// Records a payment confirmed in the sheet.
  final MarkRecurringPaid markPaid;

  /// Called by «Deshacer», without asking.
  final UndoRecurringPayment undo;

  /// Opens a route by its path, e.g. `/recurring/new`.
  final void Function(String route) onOpenRoute;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen>
    with WidgetsBindingObserver {
  static const MoneyFormat _money = MoneyFormat();
  static const int _pendingTab = 0;
  static const int _paidTab = 1;

  late LocalDate _today = _readToday();
  RecurringMonthList? _list;
  Map<String, Category> _categories = const {};
  bool _failed = false;
  int _tab = _pendingTab;

  /// Items being paid or undone: their button is disabled meanwhile.
  final Set<String> _busy = {};

  StreamSubscription<RecurringMonthList>? _listSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;

  YearMonth get _month => _today.yearMonth;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenToList();
    _listenToCategories();
  }

  @override
  void didUpdateWidget(RecurringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.watchMonth != widget.watchMonth) _listenToList();
    if (oldWidget.categories != widget.categories) _listenToCategories();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The app may have slept into a new day or month: «Vence hoy» and
    // «Vencido» depend on it.
    final today = _readToday();
    if (today == _today) return;
    setState(() => _today = today);
    _listenToList();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_listSubscription?.cancel());
    unawaited(_categoriesSubscription?.cancel());
    super.dispose();
  }

  void _listenToList() {
    unawaited(_listSubscription?.cancel());
    _list = null;
    _listSubscription = widget
        .watchMonth(_month, _today)
        .listen(
          (list) => setState(() {
            _list = list;
            _failed = false;
          }),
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

  void _openNew() => widget.onOpenRoute(recurringNewRoute);

  void _openEdit(String itemId) =>
      widget.onOpenRoute(recurringEditRoute(itemId));

  /// Opens «Confirmar pago». Its card's button is disabled while it is
  /// open, so a double tap opens one sheet.
  Future<void> _markPaid(RecurringItem item) async {
    if (_busy.contains(item.id)) return;
    setState(() => _busy.add(item.id));
    try {
      await RecurringPaySheet.show(
        context,
        item: item,
        month: _month,
        today: _readToday,
        markPaid: widget.markPaid,
      );
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  Future<void> _undo(RecurringPaidEntry entry) {
    final l10n = context.l10n;
    final view = View.of(context);
    return _run(entry.payment.recurringItemId, () async {
      await widget.undo(itemId: entry.payment.recurringItemId, month: _month);
      // The card leaves Pagados: tell screen readers where it went.
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          l10n.recurringUndoneAnnouncement(entry.name),
          TextDirection.ltr,
        ),
      );
    }, failure: l10n.recurringUndoError);
  }

  /// Runs [action] for [itemId] with its button disabled; a failure shows
  /// [failure] and leaves the card where it was.
  Future<void> _run(
    String itemId,
    Future<void> Function() action, {
    required String failure,
  }) async {
    if (_busy.contains(itemId)) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy.add(itemId));
    try {
      await action();
    } on Object {
      messenger?.showSnackBar(SnackBar(content: Text(failure)));
    } finally {
      if (mounted) setState(() => _busy.remove(itemId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The bar and the "+" float over the body (the shell extends it).
    final bottom = MediaQuery.paddingOf(context).bottom;
    final month = l10n.recurringMonthOverline(
      DateTime(_month.year, _month.month),
    );
    final list = _list;
    final showsList =
        !_failed &&
        list != null &&
        (list.state == RecurringMonthState.hasPending ||
            list.state == RecurringMonthState.allPaid);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(22, 28, 22, bottom + 40),
          children: [
            MonniPageHeader(
              overline: capitalized(month),
              title: l10n.recurringScreenTitle,
              trailingActionLabel: showsList ? l10n.recurringAddAction : null,
              onTrailingAction: showsList ? _openNew : null,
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
          l10n.recurringLoadError,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(
            color: MonniColors.of(context).text.secondary,
          ),
        ),
      ];
    }
    final list = _list;
    // Nothing until the first list, so an empty state never flashes.
    if (list == null) return const [];
    switch (list.state) {
      case RecurringMonthState.noItems:
      case RecurringMonthState.nothingDue:
        return [
          MonniEmptyState(
            glyph: MonniIconGlyph.calendar,
            title: l10n.recurringEmptyTitle,
            description: l10n.recurringEmptyDescription,
            actionLabel: l10n.recurringEmptyAction,
            onAction: _openNew,
            actionStyle: MonniEmptyStateAction.primary,
          ),
        ];
      case RecurringMonthState.allPaid:
      case RecurringMonthState.hasPending:
        final paidTab = _tab == _paidTab;
        return [
          MonniCountTabs(
            tabs: [
              MonniCountTab(
                label: l10n.recurringTabPending,
                count: list.pendingCount,
              ),
              MonniCountTab(
                label: l10n.recurringTabPaid,
                count: list.paidCount,
              ),
            ],
            selectedIndex: _tab,
            onChanged: (index) => setState(() => _tab = index),
          ),
          const SizedBox(height: 19),
          MonniHighlightCard(
            label: paidTab
                ? l10n.recurringPaidTotalLabel
                : l10n.recurringUpcomingLabel,
            value: _money.format(paidTab ? list.paidTotal : list.upcomingTotal),
          ),
          const SizedBox(height: 13),
          ...(paidTab ? _paid(list, l10n) : _pending(list, l10n)),
        ];
    }
  }

  List<Widget> _pending(RecurringMonthList list, AppLocalizations l10n) {
    if (list.pending.isEmpty) {
      return [
        MonniEmptyState(
          glyph: MonniIconGlyph.check,
          title: l10n.recurringAllPaidTitle,
          description: l10n.recurringAllPaidDescription(
            DateTime(_month.year, _month.month),
          ),
        ),
      ];
    }
    return _spaced([
      for (final occurrence in list.pending)
        pendingCard(
          occurrence,
          category: _categories[occurrence.item.categoryId],
          l10n: l10n,
          onMarkPaid: _busy.contains(occurrence.item.id)
              ? null
              : () => unawaited(_markPaid(occurrence.item)),
          onEdit: () => _openEdit(occurrence.item.id),
        ),
    ]);
  }

  List<Widget> _paid(RecurringMonthList list, AppLocalizations l10n) {
    if (list.paid.isEmpty) {
      return [
        MonniEmptyState(
          glyph: MonniIconGlyph.check,
          title: l10n.recurringNoPaymentsTitle,
          description: l10n.recurringNoPaymentsDescription,
        ),
      ];
    }
    return _spaced([
      for (final entry in list.paid)
        paidCard(
          entry,
          category: _categories[entry.categoryId],
          l10n: l10n,
          onUndo: _busy.contains(entry.payment.recurringItemId)
              ? null
              : () => unawaited(_undo(entry)),
          // A payment of a deleted item has nothing left to edit.
          onEdit: entry.item == null
              ? null
              : () => _openEdit(entry.payment.recurringItemId),
        ),
    ]);
  }

  /// [cards] with 10 px between them (Figma «Lista»).
  static List<Widget> _spaced(List<Widget> cards) => [
    for (final (index, card) in cards.indexed) ...[
      if (index > 0) const SizedBox(height: 10),
      card,
    ],
  ];
}
