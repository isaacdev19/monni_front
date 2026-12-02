import 'dart:math' as math;

import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Color of the arc of a [MonniProgressDonut].
enum MonniDonutTone {
  /// Below the warning point: `chart/on-green`.
  normal,

  /// Near the limit (85 % to 100 %): `status/warn`.
  near,

  /// Past the limit: a full ring in `status/over`.
  over,
}

/// Ring of how much of a budget is used, with the number in the middle
/// (Figma "Dona · 68%" on the budget summary). Drawn for the green card.
///
/// It is not animated: the arc is painted at its final value. Screen
/// readers hear only [semanticLabel].
class MonniProgressDonut extends StatelessWidget {
  /// Creates the donut filled to [value] (0 is empty, 1 is full).
  const MonniProgressDonut({
    required this.value,
    required this.label,
    required this.suffix,
    required this.tone,
    required this.semanticLabel,
    super.key,
  }) : assert(value >= 0, 'A progress is never negative.');

  /// Width and height of the donut.
  static const double size = 75;

  /// Width of the ring.
  static const double strokeWidth = 7;

  /// How much is used. With [MonniDonutTone.over] the ring is full.
  final double value;

  /// Number in the middle, already formatted, e.g. "68".
  final String label;

  /// Smaller text after [label], e.g. "%".
  final String suffix;

  /// Color of the arc.
  final MonniDonutTone tone;

  /// What screen readers say, e.g. "68 % del presupuesto usado".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final arc = switch (tone) {
      MonniDonutTone.normal => colors.chart.onGreen,
      MonniDonutTone.near => colors.status.warn,
      MonniDonutTone.over => colors.status.over,
    };
    final sweep = tone == MonniDonutTone.over
        ? 1.0
        : value.clamp(0, 1).toDouble();
    final number = MonniTypography.amountDonut.copyWith(
      color: colors.text.inverse,
    );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: MonniDonutPainter(
            sweep: sweep,
            track: colors.overlay.onBrandFill,
            arc: arc,
            strokeWidth: strokeWidth,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(strokeWidth + 4),
              // «112%» or «999%» shrink instead of touching the ring.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: label),
                      TextSpan(
                        text: suffix,
                        style: number.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  style: number,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the track as a full ring and the arc from 12 o'clock clockwise,
/// with rounded ends. Visible for tests.
@visibleForTesting
class MonniDonutPainter extends CustomPainter {
  /// Creates the painter; [sweep] goes from 0 (no arc) to 1 (full ring).
  const MonniDonutPainter({
    required this.sweep,
    required this.track,
    required this.arc,
    required this.strokeWidth,
  });

  /// Share of the ring covered by the arc, 0 to 1.
  final double sweep;

  /// Color of the ring under the arc.
  final Color track;

  /// Color of the arc.
  final Color arc;

  /// Width of the ring.
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawOval(rect, stroke..color = track);
    if (sweep <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * sweep,
      false,
      stroke
        ..color = arc
        ..strokeCap = sweep >= 1 ? StrokeCap.butt : StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(MonniDonutPainter oldDelegate) =>
      oldDelegate.sweep != sweep ||
      oldDelegate.track != track ||
      oldDelegate.arc != arc ||
      oldDelegate.strokeWidth != strokeWidth;
}
