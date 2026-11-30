import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:flutter/material.dart';

/// On/off switch, 37 × 22 (Figma "Switch").
class MonniSwitch extends StatelessWidget {
  /// Creates the switch. [semanticLabel] names it for screen readers.
  const MonniSwitch({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  /// Width of the track.
  static const double width = 37;

  /// Height of the track.
  static const double height = 22;

  /// Diameter of the knob.
  static const double knobSize = 16;

  /// Whether it is on.
  final bool value;

  /// Called with the new value on tap. `null` disables it.
  final ValueChanged<bool>? onChanged;

  /// Accessible name. The caller passes the text.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      onTap: enabled ? () => onChanged!(!value) : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: width,
            height: height,
            padding: const EdgeInsets.all((height - knobSize) / 2),
            decoration: BoxDecoration(
              color: value ? colors.brand.green : colors.bg.controlOff,
              borderRadius: BorderRadius.circular(height / 2),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 150),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: knobSize,
                height: knobSize,
                decoration: BoxDecoration(
                  color: colors.bg.surface,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
