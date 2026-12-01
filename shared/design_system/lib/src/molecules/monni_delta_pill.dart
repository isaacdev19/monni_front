import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Which way a value moved compared with the previous period.
enum MonniDeltaDirection {
  /// It went up: arrow up (Figma).
  up,

  /// It went down: arrow down.
  down,

  /// It did not change: no arrow.
  flat,
}

/// Small pill with the change of a value on a green card: "↑ 8,4%"
/// (Figma "Pill").
///
/// The arrow carries the direction; the colors stay the same for every
/// direction so the text keeps its contrast on green.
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
    return Semantics(
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: colors.overlay.onBrandFill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (glyph != null) ...[
              MonniIcon(glyph, size: 12, color: colors.text.inverse),
              const SizedBox(width: 2),
            ],
            Text(
              label,
              style: MonniTypography.labelSm.copyWith(
                color: colors.text.inverse,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
