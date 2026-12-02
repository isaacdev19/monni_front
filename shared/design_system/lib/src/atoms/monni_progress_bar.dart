import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:flutter/widgets.dart';

/// Fill color of a [MonniProgressBar].
enum MonniProgressTone {
  /// Below the warning point: `status/ok`.
  ok,

  /// Near the limit: `status/warn`.
  warn,

  /// Past the limit: `status/over`.
  over,
}

/// Thin bar of how much of a limit is used (Figma "Barra" in Budget row).
///
/// Decorative: it adds nothing to the semantics tree. The row that holds
/// it gives the label.
class MonniProgressBar extends StatelessWidget {
  /// Creates the bar filled to [value] (0 is empty, 1 is full).
  const MonniProgressBar({required this.value, required this.tone, super.key})
    : assert(value >= 0, 'A progress is never negative.');

  /// Height of the bar.
  static const double height = 6;

  /// How much is used. Above 1 the bar is simply full.
  final double value;

  /// Fill color.
  final MonniProgressTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final fill = switch (tone) {
      MonniProgressTone.ok => colors.status.ok,
      MonniProgressTone.warn => colors.status.warn,
      MonniProgressTone.over => colors.status.over,
    };
    const radius = BorderRadius.all(Radius.circular(5));
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(color: colors.bg.track),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value.clamp(0, 1).toDouble(),
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: fill, borderRadius: radius),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
