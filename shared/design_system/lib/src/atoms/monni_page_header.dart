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

/// Top of a screen: a small line, a big title and, optionally, a label and
/// a value on the right, such as "Balance del mes" (Figma "Encabezado" of
/// Movimientos).
class MonniPageHeader extends StatelessWidget {
  /// Creates the header. The right block shows only with [trailingValue].
  const MonniPageHeader({
    required this.overline,
    required this.title,
    this.trailingLabel,
    this.trailingValue,
    this.trailingTone = MonniValueTone.positive,
    super.key,
  });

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

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final small = MonniTypography.bodyMd.copyWith(color: colors.text.secondary);
    final value = trailingValue;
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
        ],
      ),
    );
  }
}
