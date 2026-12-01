import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Which way a value moved compared with the previous period.
enum MonniDeltaDirection {
  /// It went up: arrow up (Figma).
  up,

  /// It went down: arrow down, on coral (Figma "Baja frente al mes
  /// anterior").
  down,

  /// It did not change: no arrow.
  flat,
}

/// Small pill with the change of a value on a green card: "↑ 8,4%"
/// (Figma "Pill").
///
/// Up and flat are white on a translucent fill; down is
/// `status/danger-text` on `brand/coral-soft`.
class MonniDeltaPill extends StatelessWidget {
  /// Creates the pill.
  const MonniDeltaPill({
    required this.label,
    required this.direction,
    this.semanticLabel,
    super.key,
  });

  /// Change, already formatted, e.g. "8,4%".
  final String label;

  /// Which way it moved.
  final MonniDeltaDirection direction;

  /// What screen readers say, e.g. "Sube 8,4 %". Defaults to [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final glyph = switch (direction) {
      MonniDeltaDirection.up => MonniIconGlyph.arrowUp,
      MonniDeltaDirection.down => MonniIconGlyph.arrowDown,
      MonniDeltaDirection.flat => null,
    };
    final (fill, ink) = switch (direction) {
      MonniDeltaDirection.down => (
        colors.brand.coralSoft,
        colors.status.dangerText,
      ),
      MonniDeltaDirection.up || MonniDeltaDirection.flat => (
        colors.overlay.onBrandFill,
        colors.text.inverse,
      ),
    };
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glyph != null) ...[
              MonniIcon(glyph, size: 12, color: ink),
              const SizedBox(width: 2),
            ],
            Text(label, style: MonniTypography.labelSm.copyWith(color: ink)),
          ],
        ),
      ),
    );
  }
}
