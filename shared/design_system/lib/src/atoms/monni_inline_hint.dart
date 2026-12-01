import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// A centered help line with one highlighted word: "Usa el botón
/// **Registrar** para agregar un movimiento." (Figma "Ayuda").
class MonniInlineHint extends StatelessWidget {
  /// Creates the hint from its three parts. The caller passes the texts.
  const MonniInlineHint({
    required this.before,
    required this.highlight,
    required this.after,
    super.key,
  });

  /// Text before the highlight, with its trailing space.
  final String before;

  /// Highlighted word, in bold green.
  final String highlight;

  /// Text after the highlight, with its leading space.
  final String after;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Text.rich(
      TextSpan(
        style: MonniTypography.captionMd.copyWith(color: colors.text.tertiary),
        children: [
          TextSpan(text: before),
          TextSpan(
            text: highlight,
            style: MonniTypography.amountRow.copyWith(
              color: colors.brand.green,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
