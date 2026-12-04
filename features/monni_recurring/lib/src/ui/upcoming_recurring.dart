import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/src/domain/mark_recurring_paid.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_month_list.dart';
import 'package:monni_recurring/src/domain/recurring_occurrence.dart';
import 'package:monni_recurring/src/domain/recurring_status.dart';
import 'package:monni_recurring/src/domain/watch_recurring_month.dart';
import 'package:monni_recurring/src/ui/recurring_pay_sheet.dart';

/// The next fixed expenses still to pay this month, as small cards (Figma
/// «Próximos pagos fijos» on Inicio, 52:1436): overdue first, then by day,
/// like the Pendientes tab of Gastos fijos.
///
/// With every expense paid it shows «Todo al día». With no expense that
/// applies this month it draws nothing, not even [header], so Inicio leaves
/// no gap. A tap on a card opens «Confirmar pago».
///
/// The heading belongs to the screen that shows the section: it comes from
/// [header], as in `LatestMovements`.
class UpcomingRecurring extends StatefulWidget {
  /// Creates the section.
  const UpcomingRecurring({
    required this.watchMonth,
    required this.categories,
    required this.markPaid,
    required this.header,
    this.limit = 3,
    this.today,
    super.key,
  });

  /// Watches the list of a month.
  final WatchRecurringMonth watchMonth;

  /// Icons of the expense categories, archived ones included.
  final CategoryRepository categories;

  /// Records a payment confirmed in the sheet.
  final MarkRecurringPaid markPaid;

  /// Builds the heading above the cards.
  final Widget Function() header;

  /// How many cards to show at most.
  final int limit;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<UpcomingRecurring> createState() => _UpcomingRecurringState();
}

class _UpcomingRecurringState extends State<UpcomingRecurring>
    with WidgetsBindingObserver {
  static const MoneyFormat _money = MoneyFormat();

  late LocalDate _today = _readToday();
  RecurringMonthList? _list;
  Map<String, Category> _categories = const {};
  bool _failed = false;

  /// «Confirmar pago» is open: no card opens another one meanwhile.
  bool _paying = false;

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
  void didUpdateWidget(UpcomingRecurring oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.watchMonth != widget.watchMonth) _listenToList();
    if (oldWidget.categories != widget.categories) _listenToCategories();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // The app may have slept into a new day: «Vence hoy» and «Venció»
    // depend on it, not only on the month.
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

  Future<void> _pay(RecurringItem item) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      await RecurringPaySheet.show(
        context,
        item: item,
        month: _month,
        today: _readToday,
        markPaid: widget.markPaid,
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final Widget body;
    if (_failed) {
      body = Text(
        l10n.recurringBillLoadError,
        textAlign: TextAlign.center,
        style: MonniTypography.bodyLg.copyWith(
          color: MonniColors.of(context).text.secondary,
        ),
      );
    } else {
      final list = _list;
      // Nothing until the first list, and nothing at all without fixed
      // expenses this month: Inicio goes on as if the section were not
      // there.
      if (list == null ||
          list.state == RecurringMonthState.noItems ||
          list.state == RecurringMonthState.nothingDue) {
        return const SizedBox.shrink();
      }
      body = list.pending.isEmpty
          ? MonniNotice(
              title: l10n.recurringAllPaidTitle,
              description: l10n.recurringBillAllPaidDescription,
              variant: MonniNoticeVariant.card,
            )
          : _cards(list.pending, l10n);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [widget.header(), const SizedBox(height: 14), body],
    );
  }

  Widget _cards(List<RecurringOccurrence> pending, AppLocalizations l10n) =>
      MonniBillRow(
        slots: widget.limit,
        cards: [for (final occurrence in pending) _card(occurrence, l10n)],
      );

  MonniBillCard _card(RecurringOccurrence occurrence, AppLocalizations l10n) {
    final item = occurrence.item;
    final due = DateTime(
      occurrence.dueDate.year,
      occurrence.dueDate.month,
      occurrence.dueDate.day,
    );
    final short = _shortDate(l10n.recurringBillDate(due));
    final amount = _money.format(item.amount);
    final (status, date, spoken) = switch (occurrence.status) {
      RecurringStatus.overdue => (
        MonniBillStatus.overdue,
        l10n.recurringBillOverdue(short),
        l10n.recurringBillSemanticOverdue(item.name, due, amount),
      ),
      RecurringStatus.dueToday => (
        MonniBillStatus.dueToday,
        l10n.recurringDueToday,
        l10n.recurringBillSemanticToday(item.name, amount),
      ),
      // A pending list never holds paid items; treat one as upcoming.
      RecurringStatus.pending || RecurringStatus.paid => (
        MonniBillStatus.upcoming,
        short,
        l10n.recurringBillSemanticPending(item.name, due, amount),
      ),
    };
    final icon = _categories[item.categoryId]?.icon ?? CategoryIcon.receipt;
    return MonniBillCard(
      key: ValueKey('bill-${item.id}'),
      name: item.name,
      glyph: icon.glyph,
      tone: icon.tone,
      dateLabel: date,
      amount: amount,
      status: status,
      semanticLabel: spoken,
      semanticHint: l10n.recurringBillPayHint,
      onTap: _paying ? null : () => unawaited(_pay(item)),
    );
  }

  /// «05 nov» → «05 Nov» (Figma); a trailing period, if the locale's
  /// short month has one, goes away.
  static String _shortDate(String text) {
    final trimmed = text.endsWith('.')
        ? text.substring(0, text.length - 1)
        : text;
    return trimmed.replaceAllMapped(
      RegExp(r'(\s)(\p{Ll})', unicode: true),
      (match) => '${match[1]}${match[2]!.toUpperCase()}',
    );
  }
}
