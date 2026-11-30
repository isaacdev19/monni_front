import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Shell of a bottom sheet: grab handle, title and content.
///
/// Show it with `showModalBottomSheet` and a transparent background; the
/// shell paints the surface, the radius and the sheet shadow.
class MonniBottomSheet extends StatelessWidget {
  /// Creates the sheet with [title] over [child].
  const MonniBottomSheet({required this.title, required this.child, super.key});

  /// Top corner radius.
  static const double radius = 27;

  /// Title. The caller passes the text.
  final String title;

  /// Content under the title.
  final Widget child;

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
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: MonniTypography.headingSheet.copyWith(
                    color: colors.text.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
