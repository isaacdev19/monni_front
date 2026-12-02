import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Pale green card with a label, a big amount and an icon on the right
/// (Figma «Próximos pagos» / «Pagado este mes», 50:1276).
class MonniHighlightCard extends StatelessWidget {
  /// Creates the card.
  const MonniHighlightCard({
    required this.label,
    required this.value,
    this.glyph = MonniIconGlyph.calendar,
    super.key,
  });

  /// Small text on top, e.g. «Próximos pagos».
  final String label;

  /// Amount, already formatted, e.g. «$ 1.720.200». Shrinks to fit.
  final String value;

  /// Icon on the right.
  final MonniIconGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        decoration: BoxDecoration(
          color: colors.brand.greenPale,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: MonniTypography.bodySm.copyWith(
                      color: colors.text.sage,
                    ),
                  ),
                  const SizedBox(height: 4),
                  MonniFittedText(
                    value,
                    style: MonniTypography.amountLg.copyWith(
                      color: colors.text.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.overlay.onSoftIconWell,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: MonniIcon(glyph, size: 19, color: colors.brand.green),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
