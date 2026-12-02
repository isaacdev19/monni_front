import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Shell of a bottom sheet: grab handle, an optional overline, the title,
/// an optional close button and the content.
///
/// Show it with `showModalBottomSheet` and a transparent background; the
/// shell paints the surface, the radius and the sheet shadow.
class MonniBottomSheet extends StatelessWidget {
  /// Creates the sheet with [title] over [child].
  const MonniBottomSheet({
    required this.title,
    required this.child,
    this.overline,
    this.onClose,
    this.closeLabel,
    super.key,
  }) : assert(
         onClose == null || closeLabel != null,
         'A close button needs a label for screen readers.',
       );

  /// Top corner radius.
  static const double radius = 27;

  /// Title. The caller passes the text.
  final String title;

  /// Content under the title.
  final Widget child;

  /// Small text above the title, e.g. «Confirmar pago de». Optional.
  final String? overline;

  /// Called by the close button (an «x» on the right). `null` hides it.
  final VoidCallback? onClose;

  /// What screen readers hear for the close button, e.g. «Cerrar».
  final String? closeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(radius)),
        boxShadow: MonniShadowTheme.of(context).sheet,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.bg.controlOff,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _header(colors),
              const SizedBox(height: 16),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(MonniColors colors) {
    final top = overline;
    final close = onClose;
    final title = Semantics(
      header: true,
      child: Text(
        this.title,
        style: MonniTypography.headingSheet.copyWith(
          color: colors.text.primary,
        ),
      ),
    );
    if (top == null && close == null) return title;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (top != null) ...[
                Text(
                  top,
                  style: MonniTypography.bodySm.copyWith(
                    color: colors.text.secondary,
                  ),
                ),
                const SizedBox(height: 3),
              ],
              title,
            ],
          ),
        ),
        if (close != null) ...[
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: closeLabel,
            excludeSemantics: true,
            onTap: close,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              child: Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.bg.sunken,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: MonniIcon(
                  MonniIconGlyph.x,
                  size: 18,
                  color: colors.text.icon,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
