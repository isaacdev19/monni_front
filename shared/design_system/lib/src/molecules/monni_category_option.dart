import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// A category to pick: its tile and name (Figma "Category option").
///
/// The selected one gets a green border, a soft shadow and a check badge.
class MonniCategoryOption extends StatelessWidget {
  /// Creates the option.
  const MonniCategoryOption({
    required this.label,
    required this.glyph,
    required this.tone,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// Category name. The caller passes it.
  final String label;

  /// Category icon.
  final MonniIconGlyph glyph;

  /// Category tone.
  final MonniCategoryTone tone;

  /// Whether it is the chosen category.
  final bool selected;

  /// Called on tap.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(3, 11, 3, 9),
              decoration: BoxDecoration(
                color: colors.bg.surface,
                borderRadius: radius,
                border: Border.all(
                  color: selected ? colors.border.selected : colors.bg.surface,
                ),
                boxShadow: selected
                    ? MonniShadowTheme.of(context).selected
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MonniCategoryTile(glyph: glyph, tone: tone),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: MonniTypography.captionMd.copyWith(
                      color: selected
                          ? colors.text.primary
                          : colors.text.secondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Positioned(
                top: -6,
                right: -5,
                child: Container(
                  width: 17,
                  height: 17,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.brand.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.bg.app, width: 2),
                  ),
                  child: MonniIcon(
                    MonniIconGlyph.check,
                    size: 9,
                    color: colors.text.inverse,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
