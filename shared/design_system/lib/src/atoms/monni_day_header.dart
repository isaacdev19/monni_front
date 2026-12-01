import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Color of a day's total.
enum MonniDayTotalTone {
  /// More income than expenses: `brand/green`.
  positive,

  /// More expenses than income: `text/secondary`.
  negative,

  /// Incomes and expenses cancel out, shown as "$ 0" with no sign:
  /// `text/secondary`.
  zero,
}

/// Heading of a day in a list of movements, with the day's total on the
/// right: "Hoy  + $ 3.561.900" (Figma "Fecha").
class MonniDayHeader extends StatelessWidget {
  /// Creates the heading.
  const MonniDayHeader({
    required this.label,
    required this.total,
    required this.tone,
    super.key,
  });

  /// Day, e.g. "Hoy" or "2 de noviembre".
  final String label;

  /// Total with its sign, already formatted, e.g. "+ $ 3.561.900".
  final String total;

  /// Color of [total].
  final MonniDayTotalTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 9),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MonniTypography.titleItem.copyWith(
                  color: colors.text.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // The total is never cut: the label gives way.
          Text(
            total,
            style: MonniTypography.amountRow.copyWith(
              color: switch (tone) {
                MonniDayTotalTone.positive => colors.brand.green,
                MonniDayTotalTone.negative ||
                MonniDayTotalTone.zero => colors.text.secondary,
              },
            ),
          ),
        ],
      ),
    );
  }
}
