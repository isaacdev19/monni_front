import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Color of a segment when it is selected.
enum MonniSegmentTone {
  /// Expense red (`status/danger-text`).
  expense,

  /// Income green (`status/income`).
  income,
}

/// One option of a [MonniSegmentedControl].
@immutable
final class MonniSegment {
  /// Creates a segment.
  const MonniSegment({
    required this.label,
    required this.glyph,
    required this.tone,
  });

  /// Text of the segment. The caller passes it.
  final String label;

  /// Icon before the text.
  final MonniIconGlyph glyph;

  /// Color when selected.
  final MonniSegmentTone tone;
}

/// Two or more options, exactly one selected (Figma "Tipo de movimiento").
///
/// Without [onChanged] it is read-only: it looks the same (Figma 53:1660,
/// where the kind of a saved movement cannot change), ignores taps and
/// screen readers hear it as disabled.
class MonniSegmentedControl extends StatelessWidget {
  /// Creates the control.
  const MonniSegmentedControl({
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  /// Height of each segment.
  static const double segmentHeight = 42;

  /// The options, left to right.
  final List<MonniSegment> segments;

  /// Index of the selected option.
  final int selectedIndex;

  /// Called with the index of the tapped option. Null makes it read-only.
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    assert(segments.length >= 2, 'MonniSegmentedControl needs 2+ segments.');
    assert(
      selectedIndex >= 0 && selectedIndex < segments.length,
      'selectedIndex out of range.',
    );
    final colors = MonniColors.of(context);
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: colors.bg.sunken,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          for (final (index, segment) in segments.indexed) ...[
            if (index > 0) const SizedBox(width: 5),
            Expanded(
              child: _Segment(
                segment: segment,
                selected: index == selectedIndex,
                onTap: switch (onChanged) {
                  final onChanged? => () => onChanged(index),
                  null => null,
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final MonniSegment segment;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final color = !selected
        ? colors.text.secondary
        : switch (segment.tone) {
            MonniSegmentTone.expense => colors.status.dangerText,
            MonniSegmentTone.income => colors.status.income,
          };
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      inMutuallyExclusiveGroup: true,
      label: segment.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: MonniSegmentedControl.segmentHeight,
          decoration: BoxDecoration(
            color: selected ? colors.bg.surface : null,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected ? MonniShadowTheme.of(context).segment : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MonniIcon(segment.glyph, size: 16, color: color),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  segment.label,
                  overflow: TextOverflow.ellipsis,
                  style: MonniTypography.labelMd.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
