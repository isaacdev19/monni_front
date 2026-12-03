import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/molecules/monni_form_row_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A form card row the user types in: «Nombre», «Monto», «Día del mes»
/// (Figma 51:1356). It looks like `MonniFormRow`, with a text field where
/// the value goes.
///
/// It keeps no state: the caller owns [controller] and [focusNode] and
/// passes [errorText] when the value is wrong (Figma 51:1587). A tap
/// anywhere on the row focuses the field. Screen readers hear the field
/// with [label], and the error as soon as it shows.
class MonniFormInputRow extends StatelessWidget {
  /// Creates the row.
  const MonniFormInputRow({
    required this.glyph,
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    this.prefix,
    this.errorText,
    this.keyboardType = TextInputType.text,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters = const [],
    this.onSubmitted,
    super.key,
  });

  /// Icon on the left.
  final MonniIconGlyph glyph;

  /// Small text on top, e.g. «Monto». Also what screen readers call the
  /// field.
  final String label;

  /// Holds what the user types.
  final TextEditingController controller;

  /// Focus of the field.
  final FocusNode focusNode;

  /// Gray text while empty, e.g. «Ej. Arriendo» or «1 a 31».
  final String placeholder;

  /// Symbol before the text, e.g. «$». Gray while the field is empty.
  final String? prefix;

  /// What is wrong with the value; null when it is fine.
  final String? errorText;

  /// Keyboard to show, e.g. [TextInputType.number].
  final TextInputType keyboardType;

  /// Capitalization of what is typed.
  final TextCapitalization textCapitalization;

  /// The keyboard's action button, e.g. [TextInputAction.next].
  final TextInputAction? textInputAction;

  /// Keep the text valid while typing (the caller provides them).
  final List<TextInputFormatter> inputFormatters;

  /// Called by the keyboard's action button.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final valueStyle = MonniTypography.amountRow.copyWith(
      color: colors.text.primary,
    );
    final placeholderStyle = MonniTypography.bodySm.copyWith(
      color: colors.text.tertiary,
    );
    final symbol = prefix;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: MonniFormRowFrame(
        glyph: glyph,
        label: label,
        labelSemantics: false,
        errorText: errorText,
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final empty = controller.text.isEmpty;
            return Row(
              children: [
                if (symbol != null)
                  ExcludeSemantics(
                    child: Text(
                      '$symbol ',
                      style: empty ? placeholderStyle : valueStyle,
                    ),
                  ),
                Expanded(
                  child: Semantics(
                    label: label,
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      keyboardType: keyboardType,
                      textCapitalization: textCapitalization,
                      textInputAction: textInputAction,
                      inputFormatters: inputFormatters,
                      onSubmitted: onSubmitted,
                      style: valueStyle,
                      cursorColor: colors.brand.green,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: placeholder,
                        hintStyle: placeholderStyle,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
