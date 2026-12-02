import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icons exported from Figma (`icon/*`) and bundled as SVG assets.
///
/// Only the icons a built component needs are here; add the rest of the
/// Figma set when a sprint needs them.
enum MonniIconGlyph {
  /// `icon/home`.
  home,

  /// `icon/receipt`.
  receipt,

  /// `icon/chart`.
  chart,

  /// `icon/calendar`.
  calendar,

  /// `icon/plus`.
  plus,

  /// `icon/arrow-up`.
  arrowUp,

  /// `icon/arrow-down`.
  arrowDown,

  /// `icon/chevron`.
  chevron,

  /// `icon/bell`.
  bell,

  /// `icon/check`.
  check,

  /// `icon/x`.
  x,

  /// `icon/cart`.
  cart,

  /// `icon/coffee`.
  coffee,

  /// `icon/car`.
  car,

  /// `icon/house`.
  house,

  /// `icon/bolt`.
  bolt,

  /// `icon/wifi`.
  wifi,

  /// `icon/heart`.
  heart,

  /// `icon/book`.
  book,

  /// `icon/banknote`.
  banknote,

  /// `icon/laptop`.
  laptop,

  /// `icon/wallet`.
  wallet;

  /// Asset path inside the `design_system` package, in snake_case
  /// (`arrowUp` is `assets/icons/arrow_up.svg`).
  String get assetPath {
    final file = name.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => '_${m[0]!.toLowerCase()}',
    );
    return 'assets/icons/$file.svg';
  }
}

/// A monni icon, tinted with [color].
///
/// Decorative: it adds nothing to the semantics tree. The widget that holds
/// it gives the label.
class MonniIcon extends StatelessWidget {
  /// Creates an icon of [glyph] that is [size] pixels square.
  const MonniIcon(this.glyph, {required this.size, this.color, super.key});

  /// Package that bundles the SVG files.
  static const String package = 'design_system';

  /// Which icon to draw.
  final MonniIconGlyph glyph;

  /// Width and height in logical pixels.
  final double size;

  /// Tint. Defaults to the ambient [IconTheme] color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint =
        color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    return SvgPicture.asset(
      glyph.assetPath,
      package: package,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
