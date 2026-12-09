import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:flutter/widgets.dart';

/// Shows which step of a short sequence is on screen: one dot per step, the
/// current one wider and green (Figma first use, 55:1983). Not tappable.
class MonniPageDots extends StatelessWidget {
  /// Creates the dots.
  const MonniPageDots({
    required this.count,
    required this.current,
    required this.semanticLabel,
    super.key,
  }) : assert(
         current >= 0 && current < count,
         'The current step must be one of the steps.',
       );

  /// How many steps there are.
  final int count;

  /// Index of the step on screen, from 0.
  final int current;

  /// What screen readers hear, e.g. «Paso 1 de 3».
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Semantics(
      container: true,
      // Moving to another step is announced.
      liveRegion: true,
      label: semanticLabel,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: i == current ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? colors.brand.green : colors.bg.controlOff,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
