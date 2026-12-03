import 'dart:math' as math;

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_recurring/src/ui/recurring_text.dart';

/// What the month sheet answers: the month picked, or null for «Sin fecha
/// de fin».
final class RecurringMonthChoice {
  /// Creates the choice.
  const RecurringMonthChoice(this.month);

  /// The month picked; null when the user picked no end.
  final YearMonth? month;
}

/// The sheet that picks «Desde» or «Hasta» of a fixed expense: the year
/// between two arrows and its twelve months. Figma has no design for it;
/// it is made of design_system pieces.
abstract final class RecurringMonthSheet {
  /// Years before the current one the sheet offers.
  static const int yearsBack = 1;

  /// Years after the current one the sheet offers.
  static const int yearsAhead = 5;

  /// Opens the sheet with [selected] marked and answers what the user
  /// picks; null when they close it.
  ///
  /// Months before [earliest] are disabled («Hasta» cannot come before
  /// «Desde»). With [noneLabel], the sheet offers that option on top
  /// («Sin fecha de fin»). The years go from one before [today] to five
  /// after it, and always include [selected] and [earliest].
  static Future<RecurringMonthChoice?> show(
    BuildContext context, {
    required String title,
    required YearMonth? selected,
    required YearMonth today,
    YearMonth? earliest,
    String? noneLabel,
  }) => showModalBottomSheet<RecurringMonthChoice>(
    context: context,
    // Above the app shell, so the bottom nav does not cover the sheet.
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: _MonthSheet(
        title: title,
        selected: selected,
        today: today,
        earliest: earliest,
        noneLabel: noneLabel,
      ),
    ),
  );
}

class _MonthSheet extends StatefulWidget {
  const _MonthSheet({
    required this.title,
    required this.selected,
    required this.today,
    required this.earliest,
    required this.noneLabel,
  });

  final String title;
  final YearMonth? selected;
  final YearMonth today;
  final YearMonth? earliest;
  final String? noneLabel;

  @override
  State<_MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends State<_MonthSheet> {
  late final int _firstYear = [
    widget.today.year - RecurringMonthSheet.yearsBack,
    ?widget.selected?.year,
  ].reduce(math.min);
  late final int _lastYear = [
    widget.today.year + RecurringMonthSheet.yearsAhead,
    ?widget.selected?.year,
    ?widget.earliest?.year,
  ].reduce(math.max);
  late int _year =
      widget.selected?.year ??
      math.max(widget.today.year, widget.earliest?.year ?? 0);

  void _pick(YearMonth? month) =>
      Navigator.of(context).pop(RecurringMonthChoice(month));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final none = widget.noneLabel;
    return MonniBottomSheet(
      title: widget.title,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (none != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: MonniFilterChip(
                  label: none,
                  selected: widget.selected == null,
                  onTap: () => _pick(null),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                _YearArrow(
                  semanticLabel: l10n.recurringMonthSheetPreviousYear,
                  pointsLeft: true,
                  onTap: _year > _firstYear
                      ? () => setState(() => _year--)
                      : null,
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: MonniTypography.headingSection.copyWith(
                      color: MonniColors.of(context).text.primary,
                    ),
                  ),
                ),
                _YearArrow(
                  semanticLabel: l10n.recurringMonthSheetNextYear,
                  pointsLeft: false,
                  onTap: _year < _lastYear
                      ? () => setState(() => _year++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var row = 0; row < 4; row++) ...[
              if (row > 0) const SizedBox(height: 8),
              Row(
                children: [
                  for (var column = 0; column < 3; column++) ...[
                    if (column > 0) const SizedBox(width: 8),
                    Expanded(child: _month(l10n, row * 3 + column + 1)),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _month(AppLocalizations l10n, int number) {
    final month = YearMonth(_year, number);
    final label = capitalized(
      l10n.recurringMonthSheetMonth(DateTime(_year, number)),
    );
    final earliest = widget.earliest;
    final chip = MonniFilterChip(
      label: label,
      selected: month == widget.selected,
      onTap: () => _pick(month),
    );
    if (earliest == null || month.compareTo(earliest) >= 0) return chip;
    return Semantics(
      label: label,
      button: true,
      enabled: false,
      excludeSemantics: true,
      child: IgnorePointer(child: Opacity(opacity: 0.4, child: chip)),
    );
  }
}

/// ‹ or ›: shows the previous or the next year. `null` [onTap] disables
/// it at the ends of the range.
class _YearArrow extends StatelessWidget {
  const _YearArrow({
    required this.semanticLabel,
    required this.pointsLeft,
    required this.onTap,
  });

  final String semanticLabel;
  final bool pointsLeft;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final icon = MonniIcon(
      MonniIconGlyph.chevron,
      size: 24,
      color: MonniColors.of(context).text.icon,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Opacity(
            opacity: enabled ? 1 : 0.3,
            child: Center(
              child: pointsLeft
                  ? RotatedBox(quarterTurns: 2, child: icon)
                  : icon,
            ),
          ),
        ),
      ),
    );
  }
}
