import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Big amount field: a label, the currency symbol and the number, with a
/// line under it (Figma "Monto").
///
/// The caller owns the text: it passes the [controller] and the
/// [inputFormatters] that keep the number formatted. Long numbers shrink to
/// fit.
///
/// With [errorText] the line turns red and the message shows under it
/// (Figma 53:1945); screen readers hear it as soon as it shows.
class MonniAmountInput extends StatelessWidget {
  /// Creates the field.
  const MonniAmountInput({
    required this.label,
    required this.currencySymbol,
    required this.controller,
    this.placeholder = '0',
    this.inputFormatters = const [],
    this.focusNode,
    this.errorText,
    super.key,
  });

  /// Number of characters that fit at full size; longer text shrinks.
  static const int fullSizeLength = 9;

  /// Text above the number, e.g. "Monto".
  final String label;

  /// Symbol before the number, e.g. "$".
  final String currencySymbol;

  /// Holds the formatted number.
  final TextEditingController controller;

  /// Shown in gray while empty.
  final String placeholder;

  /// Keep the text formatted while typing (the caller provides them).
  final List<TextInputFormatter> inputFormatters;

  /// Optional focus node.
  final FocusNode? focusNode;

  /// Why the amount is wrong, e.g. «Escribe un monto mayor a 0». Null hides
  /// it.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = errorText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(7, 30, 7, 24),
      child: Column(
        children: [
          Text(
            label,
            style: MonniTypography.labelMd.copyWith(
              color: colors.text.secondary,
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final length = value.text.isEmpty
                  ? placeholder.length
                  : value.text.length;
              final scale = length <= fullSizeLength
                  ? 1.0
                  : fullSizeLength / length;
              final amountStyle = MonniTypography.displayAmount.copyWith(
                color: colors.text.primary,
                fontSize: MonniTypography.displayAmount.fontSize! * scale,
              );
              return Padding(
                padding: const EdgeInsets.only(top: 5, bottom: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      currencySymbol,
                      style: MonniTypography.displayCurrency.copyWith(
                        color: colors.text.secondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: IntrinsicWidth(
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          keyboardType: TextInputType.number,
                          inputFormatters: inputFormatters,
                          textAlign: TextAlign.center,
                          style: amountStyle,
                          cursorColor: colors.brand.green,
                          decoration: InputDecoration.collapsed(
                            hintText: placeholder,
                            hintStyle: amountStyle.copyWith(
                              color: colors.text.placeholder,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Container(
            width: 116,
            height: 2,
            decoration: BoxDecoration(
              color: error == null
                  ? colors.bg.controlOff
                  : colors.status.expense,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: MonniTypography.bodyMd.copyWith(
                  color: colors.status.dangerText,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
