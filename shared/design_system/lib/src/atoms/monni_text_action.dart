import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Color of a [MonniTextAction].
enum MonniTextActionTone {
  /// Green, e.g. «Seguir editando».
  brand,

  /// Dark red for actions that remove something, e.g. «Eliminar».
  danger,
}

/// Centered text that acts as a button, with a tall touch area (Figma
/// «Eliminar» under the fixed expense form).
class MonniTextAction extends StatelessWidget {
  /// Creates the action.
  const MonniTextAction({
    required this.label,
    required this.onPressed,
    this.tone = MonniTextActionTone.brand,
    super.key,
  });

  /// Text of the action.
  final String label;

  /// Called on tap. `null` disables it.
  final VoidCallback? onPressed;

  /// Color of the text.
  final MonniTextActionTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final color = switch (tone) {
      MonniTextActionTone.brand => colors.brand.green,
      MonniTextActionTone.danger => colors.status.dangerText,
    };
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: MonniTypography.labelMd.copyWith(
                  fontSize: 13,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
