import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/molecules/monni_form_row_frame.dart';
import 'package:flutter/material.dart';

/// A row of a form card: icon, label over value, and an optional trailing
/// widget such as a switch or a chevron (Figma "Tipo de gasto", "Fecha",
/// and the fixed expense form, 51:1356).
///
/// Without a value it shows a gray [placeholder] («Ej. Arriendo»). With an
/// [errorText] the label and the icon turn coral and the message shows
/// under the row (Figma 51:1587); screen readers hear it with the row, and
/// announce it as soon as it shows.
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
  static const double minHeight = MonniFormRowFrame.minHeight;

  /// Left edge of the label and the error, from the row's edge.
  static const double textInset = MonniFormRowFrame.textInset;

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
    final shown = value;
    final content = MonniFormRowFrame(
      glyph: glyph,
      label: label,
      errorText: errorText,
      trailing: trailing,
      body: shown != null
          ? Text(
              shown,
              style: MonniTypography.amountRow.copyWith(
                color: colors.text.primary,
              ),
            )
          : Text(
              placeholder!,
              style: MonniTypography.bodySm.copyWith(
                color: colors.text.tertiary,
              ),
            ),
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
