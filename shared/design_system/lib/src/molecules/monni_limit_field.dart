import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Small amount field for a category's limit, right aligned (Figma «Monto»,
/// «Monto · enfocado» and «Monto · error» in Editar topes, 47:1292).
///
/// It keeps no state: the caller owns [controller] and [focusNode], and
/// passes [errorText] when the value is wrong. The look follows them: gray
/// at rest, a green border while focused, a red border with an error. The
/// error message itself is shown by the row that holds the field.
class MonniLimitField extends StatelessWidget {
  /// Creates the field.
  const MonniLimitField({
    required this.controller,
    required this.focusNode,
    required this.prefix,
    required this.placeholder,
    required this.semanticLabel,
    this.inputFormatters = const [],
    this.errorText,
    super.key,
  });

  /// Width of the field.
  static const double width = 128;

  /// Height of the field.
  static const double height = 42;

  static const double _padding = 14;

  /// Holds the formatted number, e.g. "650.000".
  final TextEditingController controller;

  /// Focus of the field; the border follows it.
  final FocusNode focusNode;

  /// Symbol before the number, e.g. "$".
  final String prefix;

  /// Shown while empty, e.g. "Sin tope".
  final String placeholder;

  /// What screen readers call the field, e.g. the category name.
  final String semanticLabel;

  /// Keep the text formatted while typing (the caller provides them).
  final List<TextInputFormatter> inputFormatters;

  /// Why the value is wrong; null when it is fine. Paints the red border
  /// and is read with the field.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = errorText;
    return ListenableBuilder(
      listenable: Listenable.merge([focusNode, controller]),
      builder: (context, _) {
        final focused = focusNode.hasFocus;
        final border = error != null
            ? colors.status.expense
            : focused
            ? colors.border.selected
            : null;
        final style = MonniTypography.amountItem.copyWith(
          color: colors.text.primary,
        );
        // Long amounts shrink, never below 11 px, before they scroll.
        final fontSize = MonniFittedText.fittedFontSize(
          text: '$prefix ${controller.text}',
          style: style,
          maxWidth: width - 2 * _padding,
          textScaler: MediaQuery.textScalerOf(context),
        );
        return Semantics(
          label: semanticLabel,
          hint: error,
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: _padding),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: border == null ? colors.bg.fieldIcon : colors.bg.surface,
              borderRadius: BorderRadius.circular(12),
              border: border == null
                  ? null
                  : Border.all(color: border, width: 2),
            ),
            // The symbol sits right before the number, both on the right
            // ("$ 650.000"); a tap anywhere in the box focuses the field.
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: focusNode.requestFocus,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (controller.text.isNotEmpty)
                    ExcludeSemantics(
                      child: Text(
                        '$prefix ',
                        style: style.copyWith(fontSize: fontSize),
                      ),
                    ),
                  Flexible(
                    child: IntrinsicWidth(
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        inputFormatters: inputFormatters,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.end,
                        style: style.copyWith(fontSize: fontSize),
                        cursorColor: colors.brand.green,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          // Only while empty: a hidden hint still widens the
                          // field and pushes the number away from "$".
                          hintText: controller.text.isEmpty
                              ? placeholder
                              : null,
                          // Figma uses text/tertiary, which is 4.26:1 on
                          // this fill; «Sin tope» is information, so it
                          // takes text/secondary.
                          hintStyle: MonniTypography.bodyLg.copyWith(
                            color: colors.text.secondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
