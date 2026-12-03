import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// The look shared by the rows of a form card (`MonniFormRow` and
/// `MonniFormInputRow`): icon well, label over [body], an optional
/// [trailing] widget and the error under the row. Not exported: each row
/// decides how screen readers hear it.
class MonniFormRowFrame extends StatelessWidget {
  /// Creates the frame.
  const MonniFormRowFrame({
    required this.glyph,
    required this.label,
    required this.body,
    this.errorText,
    this.trailing,
    this.labelSemantics = true,
    super.key,
  });

  /// Minimum height of the row.
  static const double minHeight = 61;

  /// Left edge of the label and the error, from the row's edge.
  static const double textInset = 14 + 34 + 11;

  /// Icon on the left.
  final MonniIconGlyph glyph;

  /// Small text on top, e.g. «Monto».
  final String label;

  /// What goes under the label: a value, a placeholder or a text field.
  final Widget body;

  /// What is wrong, shown under the row in coral; null when it is fine.
  /// Screen readers announce it as soon as it shows.
  final String? errorText;

  /// Widget on the right: a switch, a chevron or nothing.
  final Widget? trailing;

  /// Whether screen readers hear [label] here. A row whose field already
  /// carries the label turns it off, so it is not read twice.
  final bool labelSemantics;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = errorText;
    final labelText = Text(
      label,
      style: MonniTypography.captionMd.copyWith(
        color: error == null ? colors.text.secondary : colors.status.dangerText,
      ),
    );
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
                  if (labelSemantics)
                    labelText
                  else
                    ExcludeSemantics(child: labelText),
                  const SizedBox(height: 3),
                  body,
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 11), trailing!],
          ],
        ),
      ),
    );
    // The same tree with and without an error: the row is not rebuilt
    // from scratch when the error comes or goes, so a text field in it
    // keeps its focus and what is being typed.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(textInset, 0, 14, 10),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: MonniTypography.bodyMd.copyWith(
                  color: colors.status.dangerText,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
