import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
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

  /// Largest share of the width the total can take.
  static const double maxTotalShare = 0.6;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _build(context, constraints.maxWidth),
    );
  }

  Widget _build(BuildContext context, double width) {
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
          // The label gives way first; past [maxTotalShare] of the width
          // (a long total or a large font) the total shrinks, never below
          // 11 px.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * maxTotalShare),
            child: MonniFittedText(
              total,
              textAlign: TextAlign.end,
              style: MonniTypography.amountRow.copyWith(
                color: switch (tone) {
                  MonniDayTotalTone.positive => colors.brand.green,
                  MonniDayTotalTone.negative ||
                  MonniDayTotalTone.zero => colors.text.secondary,
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
