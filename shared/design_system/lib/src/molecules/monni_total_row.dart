import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// A label and a big total on one line, e.g. «Presupuesto total  $ 2.500.000»
/// (Figma «Total» in Editar topes, 47:1389).
class MonniTotalRow extends StatelessWidget {
  /// Creates the row.
  const MonniTotalRow({required this.label, required this.value, super.key});

  /// Text on the left, e.g. "Presupuesto total".
  final String label;

  /// Total, already formatted, e.g. "$ 2.500.000". Shrinks when long,
  /// never cut.
  final String value;

  /// Largest share of the width the label takes before it wraps.
  static const double maxLabelShare = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              // With a large font the label wraps within its share instead
              // of pushing the total out.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * maxLabelShare,
                ),
                child: Text(
                  label,
                  style: MonniTypography.labelMd.copyWith(
                    color: colors.text.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MonniFittedText(
                  value,
                  textAlign: TextAlign.end,
                  style: MonniTypography.amountDonut.copyWith(
                    color: colors.text.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
