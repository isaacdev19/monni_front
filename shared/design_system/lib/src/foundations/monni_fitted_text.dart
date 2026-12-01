import 'package:flutter/widgets.dart';

/// One line of text that shrinks to fit its width, down to [minFontSize],
/// and is cut with an ellipsis after that.
///
/// Internal to the design system: components use it for amounts that can
/// grow (`$ 999.999.999.999`). Never below 11 px, the minimum text size.
class MonniFittedText extends StatelessWidget {
  /// Creates the text with [style], which must set a font size.
  const MonniFittedText(
    this.text, {
    required this.style,
    this.minFontSize = 11,
    this.textAlign = TextAlign.start,
    super.key,
  }) : assert(minFontSize >= 11, 'Text is never smaller than 11 px.');

  /// What to show.
  final String text;

  /// Style at full size.
  final TextStyle style;

  /// Smallest font size before cutting the text.
  final double minFontSize;

  /// Horizontal alignment.
  final TextAlign textAlign;

  /// The font size [text] gets in [maxWidth], between [minFontSize] and the
  /// style's size.
  static double fittedFontSize({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required TextScaler textScaler,
    double minFontSize = 11,
  }) {
    final full = style.fontSize!;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      textScaler: textScaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (width <= maxWidth || width == 0) return full;
    final fitted = (full * maxWidth / width * 2).floorToDouble() / 2;
    return fitted.clamp(minFontSize, full);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.hasBoundedWidth
            ? fittedFontSize(
                text: text,
                style: style,
                maxWidth: constraints.maxWidth,
                textScaler: MediaQuery.textScalerOf(context),
                minFontSize: minFontSize,
              )
            : style.fontSize!;
        return Text(
          text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: style.copyWith(fontSize: size),
        );
      },
    );
  }
}
