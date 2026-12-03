import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Amount field in a white box: a label, the currency symbol and a big
/// number, with a helper line under it (Figma «Valor pagado este mes» in
/// the confirm payment sheet, 12:608).
///
/// The caller owns the text: it passes the [controller] and the
/// [inputFormatters] that keep the number formatted. Long numbers shrink to
/// fit. An [errorText] replaces the helper and turns the border red.
class MonniAmountBox extends StatefulWidget {
  /// Creates the field.
  const MonniAmountBox({
    required this.label,
    required this.currencySymbol,
    required this.controller,
    this.inputFormatters = const [],
    this.helper,
    this.errorText,
    this.placeholder = '0',
    this.focusNode,
    this.autofocus = false,
    super.key,
  });

  /// Text above the number, e.g. «Valor pagado este mes».
  final String label;

  /// Symbol before the number, e.g. «$».
  final String currencySymbol;

  /// Holds the formatted number.
  final TextEditingController controller;

  /// Keep the text formatted while typing (the caller provides them).
  final List<TextInputFormatter> inputFormatters;

  /// Green line under the number, e.g. «Tu valor habitual seguirá siendo
  /// $ 1.250.000.». Optional.
  final String? helper;

  /// What is wrong with the number. Replaces [helper] while shown.
  final String? errorText;

  /// Shown in gray while empty.
  final String placeholder;

  /// Optional focus node; the box makes its own otherwise.
  final FocusNode? focusNode;

  /// Whether the field takes the focus when it shows.
  final bool autofocus;

  @override
  State<MonniAmountBox> createState() => _MonniAmountBoxState();
}

class _MonniAmountBoxState extends State<MonniAmountBox> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final error = widget.errorText;
    final note = error ?? widget.helper;
    return ListenableBuilder(
      listenable: Listenable.merge([_focusNode, widget.controller]),
      builder: (context, _) {
        final focused = _focusNode.hasFocus;
        final borderColor = error != null
            ? colors.status.expense
            : focused
            ? colors.border.selected
            : colors.border.card;
        // One node: the label, the number and the helper or error.
        return MergeSemantics(
          child: Semantics(
            label: widget.label,
            hint: note,
            // An error is read as soon as it shows.
            liveRegion: error != null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focusNode.requestFocus,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
                decoration: BoxDecoration(
                  color: colors.bg.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                  boxShadow: focused
                      ? MonniShadowTheme.of(context).selected
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Text(
                        widget.label,
                        style: MonniTypography.labelMd.copyWith(
                          color: colors.text.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    _number(context, colors),
                    if (note != null) ...[
                      const SizedBox(height: 7),
                      ExcludeSemantics(
                        child: Text(
                          note,
                          style: MonniTypography.bodyMd.copyWith(
                            color: error != null
                                ? colors.status.dangerText
                                : colors.brand.green,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _number(BuildContext context, MonniColors colors) {
    final symbolStyle = MonniTypography.amountMd.copyWith(
      color: colors.text.secondary,
    );
    final style = MonniTypography.amountXl.copyWith(
      color: colors.text.primary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final symbolWidth = scaler.scale(symbolStyle.fontSize!) + 7;
        final text = widget.controller.text.isEmpty
            ? widget.placeholder
            : widget.controller.text;
        // Long amounts shrink, never below 11 px, before they scroll.
        final fontSize = MonniFittedText.fittedFontSize(
          text: text,
          style: style,
          maxWidth: constraints.maxWidth - symbolWidth - 4,
          textScaler: scaler,
        );
        final fitted = style.copyWith(fontSize: fontSize);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            ExcludeSemantics(
              child: Text(widget.currencySymbol, style: symbolStyle),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                inputFormatters: widget.inputFormatters,
                keyboardType: TextInputType.number,
                style: fitted,
                cursorColor: colors.brand.green,
                decoration: InputDecoration.collapsed(
                  hintText: widget.placeholder,
                  hintStyle: fitted.copyWith(color: colors.text.placeholder),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
