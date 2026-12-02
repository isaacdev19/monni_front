import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/atoms/monni_primary_button.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// How the action of a [MonniEmptyState] looks.
enum MonniEmptyStateAction {
  /// Small green-soft pill, e.g. «Ver todos» on Movimientos.
  pill,

  /// The full primary button, 280 wide, e.g. «Crear presupuesto» (Figma
  /// 47:901).
  primary,
}

/// White card shown when a list has nothing to show: an icon, a title, a
/// short description and, optionally, an action (Figma "Estado vacío" on
/// Movimientos).
///
/// The action shows only when both [actionLabel] and [onAction] are given;
/// [actionStyle] picks how it looks.
class MonniEmptyState extends StatelessWidget {
  /// Creates the empty state.
  const MonniEmptyState({
    required this.title,
    required this.description,
    this.glyph = MonniIconGlyph.receipt,
    this.actionLabel,
    this.onAction,
    this.actionStyle = MonniEmptyStateAction.pill,
    super.key,
  });

  /// Icon in the round well at the top.
  final MonniIconGlyph glyph;

  /// Main line, e.g. "No hay gastos en noviembre".
  final String title;

  /// Secondary line, e.g. "Este mes todavía no registras gastos.".
  final String description;

  /// Text of the action, e.g. "Ver todos".
  final String? actionLabel;

  /// Called when the action is tapped.
  final VoidCallback? onAction;

  /// Pill or primary button.
  final MonniEmptyStateAction actionStyle;

  /// Largest width of the primary action.
  static const double primaryActionWidth = 280;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final label = actionLabel;
    final onTap = onAction;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        32,
        24,
        label != null &&
                onTap != null &&
                actionStyle == MonniEmptyStateAction.primary
            ? 28
            : 32,
      ),
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border.card),
        boxShadow: MonniShadowTheme.of(context).card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bg.fieldIcon,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 56,
              child: Center(
                child: MonniIcon(glyph, size: 24, color: colors.text.icon),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: MonniTypography.headingSection.copyWith(
                letterSpacing: 0,
                color: colors.text.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: MonniTypography.bodyLg.copyWith(
                color: colors.text.secondary,
              ),
            ),
          ),
          if (label != null &&
              onTap != null &&
              actionStyle == MonniEmptyStateAction.primary) ...[
            const SizedBox(height: 12),
            // 280 wide, or narrower on a small phone.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: primaryActionWidth),
              child: MonniPrimaryButton(label: label, onPressed: onTap),
            ),
          ] else if (label != null && onTap != null) ...[
            const SizedBox(height: 12),
            Semantics(
              button: true,
              label: label,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.brand.greenSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Text(
                      label,
                      style: MonniTypography.labelMd.copyWith(
                        fontSize: 13,
                        color: colors.brand.green,
                      ),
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
