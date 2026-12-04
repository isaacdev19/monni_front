import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';
import 'package:monni_transactions/src/ui/movements/category_index.dart';
import 'package:monni_transactions/src/ui/movements/day_label.dart';
import 'package:monni_transactions/src/ui/movements/movement_row.dart';

/// The most recent movements of any month, as a plain list (Figma
/// «Últimos movimientos» on Inicio), or an empty state when there are none.
///
/// The section heading belongs to the screen that shows the list: it comes
/// from [header], which learns whether there is anything to show (Inicio
/// hides «Ver todos» when there is not).
class LatestMovements extends StatefulWidget {
  /// Creates the list.
  const LatestMovements({
    required this.transactions,
    required this.categories,
    required this.header,
    this.limit = 4,
    this.onOpenRoute,
    this.today,
    super.key,
  });

  /// Opens a route, e.g. the edit screen of a tapped movement. `app`
  /// navigates; without it the rows do not react to taps.
  final ValueChanged<String>? onOpenRoute;

  /// Reads the latest transactions.
  final TransactionRepository transactions;

  /// Names and icons of the categories, archived ones included.
  final CategoryRepository categories;

  /// Builds the heading above the list; `hasMovements` is false until the
  /// first movements arrive.
  final Widget Function({required bool hasMovements}) header;

  /// How many movements to show.
  final int limit;

  /// Today's date, for «Hoy» and «Ayer»; defaults to the device's day.
  final LocalDate Function()? today;

  @override
  State<LatestMovements> createState() => _LatestMovementsState();
}

class _LatestMovementsState extends State<LatestMovements> {
  List<Transaction>? _latest;
  CategoryIndex? _categories;
  StreamSubscription<List<Transaction>>? _subscription;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _listenToLatest();
    _listenToCategories();
  }

  @override
  void didUpdateWidget(LatestMovements oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transactions != widget.transactions ||
        oldWidget.limit != widget.limit) {
      _listenToLatest();
    }
    if (oldWidget.categories != widget.categories) _listenToCategories();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _categories?.dispose();
    super.dispose();
  }

  void _listenToLatest() {
    unawaited(_subscription?.cancel());
    _subscription = widget.transactions
        .watchLatest(limit: widget.limit)
        .listen(
          (latest) => setState(() => _latest = latest),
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
  }

  void _onError(Object error) => setState(() => _failed = true);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = _latest;
    final hasMovements = latest != null && latest.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.header(hasMovements: hasMovements),
        const SizedBox(height: 14),
        if (_failed)
          Text(
            l10n.transactionsLoadError,
            textAlign: TextAlign.center,
            style: MonniTypography.bodyLg.copyWith(
              color: MonniColors.of(context).text.secondary,
            ),
          )
        else if (latest == null)
          const SizedBox.shrink()
        else if (latest.isEmpty)
          MonniEmptyState(
            title: l10n.transactionsLatestEmptyTitle,
            description: l10n.transactionsLatestEmptyDescription,
          )
        else
          for (final transaction in latest) _row(transaction, l10n),
      ],
    );
  }

  Widget _row(Transaction transaction, AppLocalizations l10n) {
    final today = (widget.today ?? LocalDate.today)();
    return movementRow(
      transaction,
      _categories?.of(transaction),
      l10n,
      spacing: MonniMovementRowSpacing.list,
      onOpenRoute: widget.onOpenRoute,
      day: dayLabel(transaction.date, today, l10n),
    );
  }
}
