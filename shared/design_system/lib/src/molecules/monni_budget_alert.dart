import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// How serious a [MonniBudgetAlert] is.
enum MonniBudgetAlertLevel {
  /// A category is near its limit (from 85 %): yellow.
  near,

  /// A category went over its limit: coral.
  exceeded,
}

/// Band with a bell and a sentence about a category's limit, e.g.
/// «Transporte va en 91% de su tope» (Figma «Alertas», 47:1168).
///
/// Screen readers hear [semanticLabel] (by default [message]); the bell is
/// decorative.
class MonniBudgetAlert extends StatelessWidget {
  /// Creates the alert.
  const MonniBudgetAlert({
    required this.level,
    required this.message,
    this.semanticLabel,
    super.key,
  });

  /// Yellow or coral.
  final MonniBudgetAlertLevel level;

  /// The sentence, already written by the caller. It wraps.
  final String message;

  /// What screen readers say instead of [message], e.g. «Alerta: …» so
  /// the alert stands apart from the rest of the screen.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final (fill, bell) = switch (level) {
      MonniBudgetAlertLevel.near => (
        colors.tone.yellow.bg,
        colors.tone.yellow.fg,
      ),
      MonniBudgetAlertLevel.exceeded => (
        colors.brand.coralSoft,
        colors.status.dangerText,
      ),
    };
    return Semantics(
      container: true,
      label: semanticLabel ?? message,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              MonniIcon(MonniIconGlyph.bell, size: 18, color: bell),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: MonniTypography.labelMd.copyWith(
                    fontSize: 13,
                    height: 1.3,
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
