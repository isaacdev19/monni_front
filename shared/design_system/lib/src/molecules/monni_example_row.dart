import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Whether a [MonniExampleRow] shows what to do or what not to do.
enum MonniExampleVariant {
  /// Green with a check.
  yes,

  /// Coral with an «x».
  no,
}

/// An example of what to do or what not to do (Figma «Tarjetas de crédito»,
/// 55:2024).
class MonniExampleRow extends StatelessWidget {
  /// Creates the row.
  const MonniExampleRow({
    required this.variant,
    required this.title,
    required this.description,
    required this.semanticLabel,
    super.key,
  });

  /// Do or don't.
  final MonniExampleVariant variant;

  /// The case, in bold.
  final String title;

  /// What to do with it. It wraps.
  final String description;

  /// What screen readers hear for the icon, e.g. «Sí se registra».
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final yes = variant == MonniExampleVariant.yes;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: yes ? colors.brand.greenSoft : colors.brand.coralSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          spacing: 12,
          children: [
            Semantics(
              label: semanticLabel,
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: yes ? colors.brand.green : colors.status.dangerText,
                  shape: BoxShape.circle,
                ),
                child: MonniIcon(
                  yes ? MonniIconGlyph.check : MonniIconGlyph.x,
                  size: 18,
                  color: colors.text.inverse,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: MonniTypography.labelMd.copyWith(
                      fontSize: 13,
                      color: colors.text.primary,
                    ),
                  ),
                  Text(
                    description,
                    style: MonniTypography.bodySm.copyWith(
                      color: colors.text.icon,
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
