import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Kind of total a [MonniStatTile] shows.
enum MonniStatTone {
  /// Green tile with an arrow down (money in).
  income,

  /// Coral tile with an arrow up (money out).
  expense,
}

/// Tile with a month total: icon, label and amount (Figma "Ingresos" and
/// "Gastos" on Inicio).
class MonniStatTile extends StatelessWidget {
  /// Creates the tile.
  const MonniStatTile({
    required this.label,
    required this.value,
    required this.tone,
    super.key,
  });

  /// Text above the amount, e.g. "Ingresos".
  final String label;

  /// Amount, already formatted, e.g. "$ 3.800.000". Long amounts shrink,
  /// never below 11 px.
  final String value;

  /// Income or expense colors and arrow.
  final MonniStatTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final (fill, glyph, iconColor) = switch (tone) {
      MonniStatTone.income => (
        colors.brand.greenSoft,
        MonniIconGlyph.arrowDown,
        colors.brand.green,
      ),
      MonniStatTone.expense => (
        colors.brand.coralSoft,
        MonniIconGlyph.arrowUp,
        colors.status.expense,
      ),
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(19),
        ),
        child: Row(
          children: [
            Container(
              width: 31,
              height: 31,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.overlay.onSoftIconWell,
                borderRadius: BorderRadius.circular(10),
              ),
              child: MonniIcon(glyph, size: 17, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MonniTypography.bodySm.copyWith(
                      color: colors.text.secondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  MonniFittedText(
                    value,
                    style: MonniTypography.amountSm.copyWith(
                      color: colors.text.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
