import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Color of a value: green when positive, red when negative, ink when
/// neutral, gray when it is exactly zero.
enum MonniValueTone {
  /// `brand/green`.
  positive,

  /// `status/danger-text`.
  negative,

  /// `text/primary`.
  neutral,

  /// Exactly zero, e.g. the balance of a month without movements:
  /// `text/secondary`.
  zero,
}

/// Top of a screen: a small line, a big title and, optionally, on the
/// right either a label and a value, such as "Balance del mes" (Figma
/// "Encabezado" of Movimientos), or a text action, such as "Cancelar"
/// (Editar topes, 47:1293).
class MonniPageHeader extends StatelessWidget {
  /// Creates the header. The right block shows a value with
  /// [trailingValue], or an action with [trailingActionLabel] and
  /// [onTrailingAction]; never both.
  const MonniPageHeader({
    required this.overline,
    required this.title,
    this.trailingLabel,
    this.trailingValue,
    this.trailingTone = MonniValueTone.positive,
    this.trailingActionLabel,
    this.onTrailingAction,
    super.key,
  }) : assert(
         trailingValue == null || trailingActionLabel == null,
         'Show a value or an action on the right, not both.',
       );

  /// Small text above the title, e.g. "Noviembre 2026".
  final String overline;

  /// Screen title, e.g. "Movimientos".
  final String title;

  /// Small text above the value, e.g. "Balance del mes".
  final String? trailingLabel;

  /// Value on the right, already formatted, e.g. "$ 2.455.600".
  final String? trailingValue;

  /// Color of [trailingValue].
  final MonniValueTone trailingTone;

  /// Green text action on the right, e.g. "Cancelar".
  final String? trailingActionLabel;

  /// Called when [trailingActionLabel] is tapped.
  final VoidCallback? onTrailingAction;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final small = MonniTypography.bodyMd.copyWith(color: colors.text.secondary);
    final value = trailingValue;
    final action = trailingActionLabel;
    final onAction = onTrailingAction;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(overline, style: small),
                const SizedBox(height: 4),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MonniTypography.headingPage.copyWith(
                      color: colors.text.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 12),
            Flexible(
              // Right edge, like Figma; long values shrink within the slot.
              child: Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (trailingLabel != null)
                        Text(trailingLabel!, style: small),
                      const SizedBox(height: 3),
                      MonniFittedText(
                        value,
                        textAlign: TextAlign.end,
                        style: MonniTypography.amountItem.copyWith(
                          color: switch (trailingTone) {
                            MonniValueTone.positive => colors.brand.green,
                            MonniValueTone.negative => colors.status.dangerText,
                            MonniValueTone.neutral => colors.text.primary,
                            MonniValueTone.zero => colors.text.secondary,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (action != null && onAction != null) ...[
            const SizedBox(width: 12),
            Semantics(
              button: true,
              label: action,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAction,
                // Taller than the text, so it is easy to tap; the title
                // block sets where it sits.
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, top: 12, bottom: 8),
                  child: Text(
                    action,
                    style: MonniTypography.labelMd.copyWith(
                      fontSize: 13,
                      color: colors.brand.green,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
