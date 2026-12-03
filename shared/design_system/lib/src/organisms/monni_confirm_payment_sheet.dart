import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/atoms/monni_primary_button.dart';
import 'package:design_system/src/atoms/monni_switch.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/organisms/monni_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// Sheet that confirms paying a fixed expense (Figma «Confirmar pago»,
/// 12:549 and 12:608): the usual amount, a switch for «¿El valor cambió
/// este mes?» and, when it is on, the field for this month's amount.
///
/// It keeps no state: the caller holds the switch and the field's
/// controller, and builds [amountField] (usually a `MonniAmountBox`). Open
/// it with `showModalBottomSheet` and a transparent background.
class MonniConfirmPaymentSheet extends StatelessWidget {
  /// Creates the sheet.
  const MonniConfirmPaymentSheet({
    required this.overline,
    required this.title,
    required this.usualLabel,
    required this.usualAmount,
    required this.changedLabel,
    required this.changedHelp,
    required this.changed,
    required this.onChangedToggle,
    required this.amountField,
    required this.confirmLabel,
    required this.onConfirm,
    required this.closeLabel,
    required this.onClose,
    this.isSaving = false,
    this.errorText,
    super.key,
  });

  /// Small text above the name, e.g. «Confirmar pago de».
  final String overline;

  /// Name of the expense, e.g. «Arriendo».
  final String title;

  /// Label of the usual amount, e.g. «Valor habitual».
  final String usualLabel;

  /// The usual amount, already formatted, e.g. «$ 1.250.000».
  final String usualAmount;

  /// The question, e.g. «¿El valor cambió este mes?».
  final String changedLabel;

  /// Under the question, e.g. «El cambio se aplicará solo a noviembre.».
  final String changedHelp;

  /// Whether the amount changed this month; shows [amountField].
  final bool changed;

  /// Called by the switch.
  final ValueChanged<bool> onChangedToggle;

  /// Field for this month's amount, shown while [changed].
  final Widget amountField;

  /// Text of the button, e.g. «Confirmar pago».
  final String confirmLabel;

  /// Called by the button. `null` disables it, e.g. with an invalid amount.
  final VoidCallback? onConfirm;

  /// Shows a spinner on the button and ignores taps.
  final bool isSaving;

  /// Why the last save failed, shown over the button so the user can try
  /// again. Null hides it.
  final String? errorText;

  /// What screen readers hear for the close button, e.g. «Cerrar».
  final String closeLabel;

  /// Called by the close button.
  final VoidCallback onClose;

  /// Most of the «Valor habitual» strip its label may take.
  static const double maxLabelShare = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: '$overline $title',
      child: MonniBottomSheet(
        overline: overline,
        title: title,
        onClose: onClose,
        closeLabel: closeLabel,
        // The fields scroll; the error and the button stay pinned under
        // them, so the button is in view even with the keyboard open.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _usual(colors),
                    _changedRow(colors),
                    if (changed) ...[const SizedBox(height: 16), amountField],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 17),
            if (errorText case final error?) ...[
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
              const SizedBox(height: 10),
            ],
            MonniPrimaryButton(
              label: confirmLabel,
              glyph: MonniIconGlyph.check,
              onPressed: onConfirm,
              isLoading: isSaving,
            ),
          ],
        ),
      ),
    );
  }

  Widget _usual(MonniColors colors) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: colors.brand.greenPale,
        borderRadius: BorderRadius.circular(15),
      ),
      // Like MonniTotalRow: with a large font the label wraps within its
      // share and the amount keeps the rest, at the right.
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * maxLabelShare,
              ),
              child: Text(
                usualLabel,
                style: MonniTypography.labelMd.copyWith(
                  color: colors.text.sage,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MonniFittedText(
                usualAmount,
                textAlign: TextAlign.end,
                style: MonniTypography.amountMd.copyWith(
                  color: colors.text.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _changedRow(MonniColors colors) => Container(
    padding: const EdgeInsets.fromLTRB(2, 19, 2, 16),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: colors.border.divider)),
    ),
    child: Row(
      children: [
        Expanded(
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  changedLabel,
                  style: MonniTypography.amountRow.copyWith(
                    color: colors.text.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  changedHelp,
                  style: MonniTypography.bodySm.copyWith(
                    color: colors.text.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        MonniSwitch(
          value: changed,
          onChanged: isSaving ? null : onChangedToggle,
          semanticLabel: '$changedLabel $changedHelp',
        ),
      ],
    ),
  );
}
