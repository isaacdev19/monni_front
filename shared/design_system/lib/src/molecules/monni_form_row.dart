import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// A row of a form card: icon, label over value, and an optional trailing
/// widget such as a switch or a chevron (Figma "Tipo de gasto", "Fecha").
class MonniFormRow extends StatelessWidget {
  /// Creates the row.
  const MonniFormRow({
    required this.glyph,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
    super.key,
  });

  /// Minimum height of the row.
  static const double minHeight = 61;

  /// Icon on the left.
  final MonniIconGlyph glyph;

  /// Small text on top, e.g. "Fecha".
  final String label;

  /// Bold text under it, e.g. "Hoy, 4 de noviembre". Already formatted.
  final String value;

  /// Widget on the right: a switch, a chevron or nothing.
  final Widget? trailing;

  /// Called when the row is tapped. `null` makes it static.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.bg.fieldIcon,
                borderRadius: BorderRadius.circular(11),
              ),
              child: MonniIcon(glyph, size: 19, color: colors.text.icon),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: MonniTypography.captionMd.copyWith(
                      color: colors.text.secondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: MonniTypography.amountRow.copyWith(
                      color: colors.text.primary,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 11), trailing!],
          ],
        ),
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
