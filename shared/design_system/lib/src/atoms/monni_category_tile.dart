import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:flutter/widgets.dart';

/// The six category tones of the design (`tone/*`).
enum MonniCategoryTone {
  /// `tone/lilac`.
  lilac,

  /// `tone/blue`.
  blue,

  /// `tone/yellow`.
  yellow,

  /// `tone/green`.
  green,

  /// `tone/mint`.
  mint,

  /// `tone/coral`.
  coral;

  /// Icon and background colors of this tone.
  MonniTone colorsIn(MonniToneColors tones) => switch (this) {
    lilac => tones.lilac,
    blue => tones.blue,
    yellow => tones.yellow,
    green => tones.green,
    mint => tones.mint,
    coral => tones.coral,
  };
}

/// A category icon on its tone (Figma "Category tile").
///
/// Decorative: the widget that holds it gives the label.
class MonniCategoryTile extends StatelessWidget {
  /// Creates a tile of [glyph] in [tone], [size] pixels square.
  const MonniCategoryTile({
    required this.glyph,
    required this.tone,
    this.size = defaultSize,
    super.key,
  });

  /// Size in the category option and the budget row.
  static const double defaultSize = 37;

  /// Corner radius.
  static const double radius = 12;

  /// Which icon to draw.
  final MonniIconGlyph glyph;

  /// Which tone paints it.
  final MonniCategoryTone tone;

  /// Width and height in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = tone.colorsIn(MonniColors.of(context).tone);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: MonniIcon(glyph, size: size * 19 / 37, color: colors.fg),
    );
  }
}
