import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/atoms/monni_progress_bar.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// How much of its limit a category used. The caller decides it from the
/// budget rules (normal below 85 %, near the limit up to 100 %, exceeded
/// above it); this widget only paints it.
enum MonniBudgetStatus {
  /// Below 85 %: green bar.
  normal,

  /// From 85 % up to the limit: yellow bar.
  nearLimit,

  /// Above the limit: full coral bar and the percentage in red.
  exceeded,

  /// Spending without a limit: no percentage and no bar.
  noLimit,
}

/// A category in the budget: its tile, name, the share of its limit used
/// with a bar, and «$ 452.000 de $ 650.000» (Figma "Budget row" 9:180 and
/// «sin tope» 47:1277).
///
/// Screen readers hear the row as one element.
class MonniBudgetRow extends StatelessWidget {
  /// Creates the row.
  const MonniBudgetRow({
    required this.name,
    required this.glyph,
    required this.tone,
    required this.status,
    required this.spentLabel,
    required this.limitLabel,
    this.percentLabel,
    this.progress = 0,
    this.showDivider = true,
    super.key,
  }) : assert(progress >= 0, 'A progress is never negative.');

  /// Category name, e.g. "Alimentación". Cut with "…" when long.
  final String name;

  /// Category icon.
  final MonniIconGlyph glyph;

  /// Category tone. It does not change with [status].
  final MonniCategoryTone tone;

  /// How much of the limit is used.
  final MonniBudgetStatus status;

  /// Share used, already formatted, e.g. "70%". Not shown for
  /// [MonniBudgetStatus.noLimit].
  final String? percentLabel;

  /// Share used for the bar: 0.7 is 70 %. Above 1 the bar is full.
  final double progress;

  /// Amount spent, e.g. "$ 452.000". Never cut: it shrinks.
  final String spentLabel;

  /// Text after the amount, e.g. "de $ 650.000" or "sin tope".
  final String limitLabel;

  /// Whether a divider closes the row (off for the last one).
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final hasLimit = status != MonniBudgetStatus.noLimit;
    final percent = percentLabel;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(bottom: BorderSide(color: colors.border.divider))
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonniCategoryTile(glyph: glyph, tone: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MonniTypography.titleItem.copyWith(
                              color: colors.text.primary,
                            ),
                          ),
                        ),
                        if (hasLimit && percent != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            percent,
                            style: MonniTypography.labelMd.copyWith(
                              color: status == MonniBudgetStatus.exceeded
                                  ? colors.status.dangerText
                                  : colors.text.secondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (hasLimit)
                      Padding(
                        padding: const EdgeInsets.only(top: 7, bottom: 6),
                        child: MonniProgressBar(
                          value: status == MonniBudgetStatus.exceeded
                              ? 1
                              : progress,
                          tone: switch (status) {
                            MonniBudgetStatus.nearLimit =>
                              MonniProgressTone.warn,
                            MonniBudgetStatus.exceeded =>
                              MonniProgressTone.over,
                            _ => MonniProgressTone.ok,
                          },
                        ),
                      ),
                    // The limit text drops to a second line before the
                    // amount gets cut.
                    Wrap(
                      spacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        MonniFittedText(
                          spentLabel,
                          style: MonniTypography.amountTiny.copyWith(
                            color: colors.text.secondary,
                          ),
                        ),
                        Text(
                          limitLabel,
                          style: MonniTypography.captionSm.copyWith(
                            color: colors.text.tertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
