import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/molecules/monni_limit_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A category and the field for its limit, with the error under it when
/// the value is wrong (Figma «Fila · Alimentación» and «Fila · Transporte»
/// in Editar topes, 47:1336 and 47:1450).
class MonniLimitRow extends StatelessWidget {
  /// Creates the row.
  const MonniLimitRow({
    required this.name,
    required this.glyph,
    required this.tone,
    required this.controller,
    required this.focusNode,
    required this.prefix,
    required this.placeholder,
    this.inputFormatters = const [],
    this.errorText,
    this.showDivider = true,
    super.key,
  });

  /// Category name, e.g. "Alimentación". Cut with "…" when long.
  final String name;

  /// Category icon.
  final MonniIconGlyph glyph;

  /// Category tone.
  final MonniCategoryTone tone;

  /// Holds the formatted limit.
  final TextEditingController controller;

  /// Focus of the field.
  final FocusNode focusNode;

  /// Symbol before the number, e.g. "$".
  final String prefix;

  /// Shown while empty, e.g. "Sin tope".
  final String placeholder;

  /// Keep the text formatted while typing.
  final List<TextInputFormatter> inputFormatters;

  /// Why the value is wrong, e.g. "Escribe un monto mayor a 0"; null when
  /// it is fine.
  final String? errorText;

  /// Whether a divider closes the row (off for the last one).
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = errorText;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(bottom: BorderSide(color: colors.border.divider))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                MonniCategoryTile(glyph: glyph, tone: tone),
                const SizedBox(width: 12),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MonniTypography.titleItem.copyWith(
                        color: colors.text.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                MonniLimitField(
                  controller: controller,
                  focusNode: focusNode,
                  prefix: prefix,
                  placeholder: placeholder,
                  semanticLabel: name,
                  inputFormatters: inputFormatters,
                  errorText: error,
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 4),
              // The field reads the error already.
              ExcludeSemantics(
                child: Text(
                  error,
                  textAlign: TextAlign.end,
                  style: MonniTypography.captionSm.copyWith(
                    color: colors.status.dangerText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
