import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// A row of a form card: icon, label over value, and an optional trailing
/// widget such as a switch or a chevron (Figma "Tipo de gasto", "Fecha",
/// and the fixed expense form, 51:1356).
///
/// Without a value it shows a gray [placeholder] («Ej. Arriendo»). With an
/// [errorText] the label and the icon turn coral and the message shows
/// under the row (Figma 51:1587); screen readers hear it with the row.
class MonniFormRow extends StatelessWidget {
  /// Creates the row.
  const MonniFormRow({
    required this.glyph,
    required this.label,
    required this.value,
    this.placeholder,
    this.errorText,
    this.trailing,
    this.onTap,
    super.key,
  }) : assert(
         value != null || placeholder != null,
         'A row without a value needs a placeholder.',
       );

  /// Minimum height of the row.
  static const double minHeight = 61;

  /// Left edge of the label and the error, from the row's edge.
  static const double textInset = 14 + 34 + 11;

  /// The chevron of rows that open a picker («Categoría», «Desde»).
  static Widget chevron() => const _Chevron();

  /// Icon on the left.
  final MonniIconGlyph glyph;

  /// Small text on top, e.g. "Fecha".
  final String label;

  /// Bold text under it, e.g. "Hoy, 4 de noviembre". Already formatted.
  /// `null` shows [placeholder] instead.
  final String? value;

  /// Gray text while there is no [value], e.g. «Ej. Arriendo».
  final String? placeholder;

  /// What is wrong with the value, e.g. «Escribe un nombre». `null` when
  /// it is fine.
  final String? errorText;

  /// Widget on the right: a switch, [chevron] or nothing.
  final Widget? trailing;

  /// Called when the row is tapped. `null` makes it static.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = errorText;
    final shown = value;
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
                color: error == null
                    ? colors.bg.fieldIcon
                    : colors.brand.coralSoft,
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
                      color: error == null
                          ? colors.text.secondary
                          : colors.status.dangerText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (shown != null)
                    Text(
                      shown,
                      style: MonniTypography.amountRow.copyWith(
                        color: colors.text.primary,
                      ),
                    )
                  else
                    Text(
                      placeholder!,
                      style: MonniTypography.bodySm.copyWith(
                        color: colors.text.tertiary,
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
    final content = error == null
        ? row
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              row,
              Padding(
                padding: const EdgeInsets.fromLTRB(textInset, 0, 14, 10),
                child: Text(
                  error,
                  style: MonniTypography.bodyMd.copyWith(
                    color: colors.status.dangerText,
                  ),
                ),
              ),
            ],
          );
    if (onTap == null) return MergeSemantics(child: content);
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => MonniIcon(
    MonniIconGlyph.chevron,
    size: 24,
    color: MonniColors.of(context).text.icon,
  );
}
