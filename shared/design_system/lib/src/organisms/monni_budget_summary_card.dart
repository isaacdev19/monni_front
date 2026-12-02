import 'package:design_system/src/atoms/monni_progress_donut.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/organisms/monni_summary_card.dart'
    show MonniSummaryTone;
import 'package:flutter/widgets.dart';

/// Green card at the top of Presupuesto: what is left to spend, a donut of
/// the share used, and the spent and budgeted totals (Figma «Resumen del
/// presupuesto» in 11:399, and the «mes nuevo» state with no arc in 47:976).
class MonniBudgetSummaryCard extends StatelessWidget {
  /// Creates the card. A new month passes `progress: 0` and "0".
  const MonniBudgetSummaryCard({
    required this.availableLabel,
    required this.available,
    required this.spentLabel,
    required this.spent,
    required this.limitLabel,
    required this.limit,
    required this.progress,
    required this.percentLabel,
    required this.percentSuffix,
    required this.donutTone,
    required this.donutSemanticLabel,
    this.availableTone = MonniSummaryTone.positive,
    super.key,
  });

  /// Smallest size of a long available amount before it is cut.
  static const double minAvailableFontSize = 18;

  /// Text above the big amount, e.g. "Disponible para gastar".
  final String availableLabel;

  /// What is left, already formatted, e.g. "$ 791.000" or "− $ 300.000".
  final String available;

  /// White, or coral-soft when [available] is negative (as on Inicio).
  final MonniSummaryTone availableTone;

  /// Label of the spent total, e.g. "Gastado".
  final String spentLabel;

  /// Spent total, e.g. "$ 1.709.000".
  final String spent;

  /// Label of the budget total, e.g. "Presupuesto".
  final String limitLabel;

  /// Budget total, e.g. "$ 2.500.000".
  final String limit;

  /// Share of the budget used: 0.68 is 68 %.
  final double progress;

  /// Number in the donut, e.g. "68".
  final String percentLabel;

  /// Smaller text after the number, e.g. "%".
  final String percentSuffix;

  /// Color of the donut arc.
  final MonniDonutTone donutTone;

  /// What screen readers say for the donut, e.g. "68 % del presupuesto
  /// usado".
  final String donutSemanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final inverse = colors.text.inverse;
    final muted = colors.overlay.onBrandTextMuted;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.brand.greenCard,
        borderRadius: BorderRadius.circular(23),
        boxShadow: MonniShadowTheme.of(context).raised,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          availableLabel,
                          style: MonniTypography.bodySm.copyWith(color: muted),
                        ),
                        const SizedBox(height: 5),
                        MonniFittedText(
                          available,
                          minFontSize: minAvailableFontSize,
                          style: MonniTypography.displayBudget.copyWith(
                            color: switch (availableTone) {
                              MonniSummaryTone.positive => inverse,
                              MonniSummaryTone.negative =>
                                colors.brand.coralSoft,
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                MonniProgressDonut(
                  value: progress,
                  label: percentLabel,
                  suffix: percentSuffix,
                  tone: donutTone,
                  semanticLabel: donutSemanticLabel,
                ),
              ],
            ),
            const SizedBox(height: 17),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colors.overlay.onBrandFill),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _total(spentLabel, spent, muted, inverse)),
                    const SizedBox(width: 20),
                    Expanded(child: _total(limitLabel, limit, muted, inverse)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _total(String label, String value, Color muted, Color inverse) =>
      MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: MonniTypography.captionSm.copyWith(color: muted),
            ),
            const SizedBox(height: 3),
            MonniFittedText(
              value,
              style: MonniTypography.amountXs.copyWith(color: inverse),
            ),
          ],
        ),
      );
}
