import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// A numbered step that explains how something works (Figma «Así funciona»,
/// 55:1997).
class MonniStepCard extends StatelessWidget {
  /// Creates the card.
  const MonniStepCard({
    required this.number,
    required this.tone,
    required this.title,
    required this.description,
    super.key,
  });

  /// Number in the circle.
  final int number;

  /// Background of the circle. The number is always `text/primary`: the
  /// tone's own color does not reach 4.5:1 on it.
  final MonniCategoryTone tone;

  /// What to do, in bold.
  final String title;

  /// More detail. It wraps.
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.bg.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.border.card),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tone.colorsIn(colors.tone).bg,
                shape: BoxShape.circle,
              ),
              // Keeps the number inside the circle with large fonts.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$number',
                  style: MonniTypography.brandMark.copyWith(
                    color: colors.text.primary,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(
                    title,
                    style: MonniTypography.labelLg.copyWith(
                      color: colors.text.primary,
                    ),
                  ),
                  Text(
                    description,
                    style: MonniTypography.bodyLg.copyWith(
                      color: colors.text.secondary,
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
