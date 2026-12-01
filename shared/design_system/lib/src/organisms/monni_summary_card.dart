import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/molecules/monni_delta_pill.dart';
import 'package:flutter/material.dart';

/// Sign of the amount on a [MonniSummaryCard].
enum MonniSummaryTone {
  /// Zero or more: white amount.
  positive,

  /// Below zero: `brand/coral-soft` amount (Figma "Disponible negativo").
  negative,
}

/// Big green card with the month available and its change (Figma
/// "Disponible del mes").
///
/// The pill shows only with [deltaLabel]. With no previous month to compare
/// with, leave [deltaLabel] null and pass the explanation as
/// [deltaCaption]: it shows alone (Figma "Sin mes anterior para comparar").
class MonniSummaryCard extends StatelessWidget {
  /// Creates the card.
  const MonniSummaryCard({
    required this.label,
    required this.amount,
    this.tone = MonniSummaryTone.positive,
    this.deltaLabel,
    this.deltaDirection = MonniDeltaDirection.up,
    this.deltaCaption,
    this.deltaSemanticLabel,
    super.key,
  });

  /// Smallest size of a long amount before it is cut.
  static const double minAmountFontSize = 22;

  /// Text above the amount, e.g. "Disponible del mes".
  final String label;

  /// Amount, already formatted, e.g. "$ 2.455.600" or "- $ 320.000".
  final String amount;

  /// Color of [amount]: white, or coral when the available is negative.
  final MonniSummaryTone tone;

  /// Change, e.g. "8,4%". Null hides the pill.
  final String? deltaLabel;

  /// Which way the amount moved.
  final MonniDeltaDirection deltaDirection;

  /// Text after the pill, e.g. "vs. mes anterior", or alone when there is
  /// no pill, e.g. "Aún no hay un mes anterior para comparar". Null with no
  /// [deltaLabel] hides the variation row.
  final String? deltaCaption;

  /// What screen readers say for the pill, e.g. "Sube 8,4 %".
  final String? deltaSemanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final muted = colors.overlay.onBrandTextMuted;
    final delta = deltaLabel;
    final caption = deltaCaption;
    return MergeSemantics(
      child: Container(
        // Full width, with or without the variation row (Figma "w-full").
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.brand.greenCard,
          borderRadius: BorderRadius.circular(27),
          boxShadow: MonniShadowTheme.of(context).raised,
        ),
        child: Stack(
          children: [
            const Positioned(right: -65, top: -80, child: _Orb(size: 160)),
            const Positioned(right: 28, bottom: -65, child: _Orb(size: 90)),
            Padding(
              padding: const EdgeInsets.fromLTRB(23, 24, 23, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: MonniTypography.bodyLg.copyWith(color: muted),
                  ),
                  const SizedBox(height: 7),
                  MonniFittedText(
                    amount,
                    minFontSize: minAmountFontSize,
                    style: MonniTypography.displayBalance.copyWith(
                      color: switch (tone) {
                        MonniSummaryTone.positive => colors.text.inverse,
                        MonniSummaryTone.negative => colors.brand.coralSoft,
                      },
                    ),
                  ),
                  if (delta != null || caption != null) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (delta != null)
                          MonniDeltaPill(
                            label: delta,
                            direction: deltaDirection,
                            semanticLabel: deltaSemanticLabel,
                          ),
                        if (delta != null && caption != null)
                          const SizedBox(width: 8),
                        if (caption != null)
                          Flexible(
                            child: Text(
                              caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MonniTypography.bodyMd.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Decorative circle on the card.
class _Orb extends StatelessWidget {
  const _Orb({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MonniColors.of(context).overlay.onBrandOrb,
        shape: BoxShape.circle,
      ),
    ),
  );
}
