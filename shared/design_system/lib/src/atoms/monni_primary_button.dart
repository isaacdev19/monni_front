import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Full-width green button, 54 px tall (Figma "Primary button"), with an
/// optional icon before the label ("Con ícono").
class MonniPrimaryButton extends StatelessWidget {
  /// Creates the button with [label].
  const MonniPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.glyph,
    super.key,
  });

  /// Height of the button.
  static const double height = 54;

  /// Corner radius.
  static const double radius = 17;

  /// Text of the button. The caller passes it.
  final String label;

  /// Called on tap. `null` disables the button.
  final VoidCallback? onPressed;

  /// Shows a spinner instead of the label and ignores taps.
  final bool isLoading;

  /// Icon before the label, e.g. the check of «Confirmar pago». Optional.
  final MonniIconGlyph? glyph;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final enabled = onPressed != null && !isLoading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onPressed == null && !isLoading ? 0.45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: enabled ? MonniShadowTheme.of(context).button : null,
          ),
          child: Material(
            color: colors.brand.green,
            borderRadius: BorderRadius.circular(radius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: Center(
                  child: isLoading
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: colors.text.inverse,
                          ),
                        )
                      : _label(colors),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(MonniColors colors) {
    final text = Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: MonniTypography.buttonPrimary.copyWith(color: colors.text.inverse),
    );
    final icon = glyph;
    if (icon == null) return text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MonniIcon(icon, size: 17, color: colors.text.inverse),
          const SizedBox(width: 7),
          Flexible(child: text),
        ],
      ),
    );
  }
}
