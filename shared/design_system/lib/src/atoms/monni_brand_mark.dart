import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// The monni logo: a green square with the initial and, next to it, the
/// name (Figma "Marca").
class MonniBrandMark extends StatelessWidget {
  /// Creates the logo for [name]. The caller passes the app name.
  const MonniBrandMark({required this.name, this.showName = true, super.key})
    : round = false,
      assert(name != '', 'The brand name cannot be empty.');

  /// Creates the large round mark of the welcome step, without the name
  /// (Figma 55:1984). It is a picture, so it ignores the user's font size.
  const MonniBrandMark.round({required this.name, super.key})
    : round = true,
      showName = false,
      assert(name != '', 'The brand name cannot be empty.');

  /// Size of the green square.
  static const double markSize = 30;

  /// Diameter of the round mark.
  static const double roundSize = 88;

  /// App name, e.g. "monni". The mark shows its first letter.
  final String name;

  /// Whether it is the large round mark.
  final bool round;

  /// Whether the name shows next to the mark.
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final mark = Container(
      width: round ? roundSize : markSize,
      height: round ? roundSize : markSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.brand.green,
        borderRadius: BorderRadius.circular(round ? roundSize / 2 : 10),
      ),
      child: Text(
        name.characters.first,
        textScaler: round ? TextScaler.noScaling : null,
        style: MonniTypography.brandMark.copyWith(
          color: colors.text.inverse,
          fontSize: round ? 44 : null,
        ),
      ),
    );
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          if (showName) ...[
            const SizedBox(width: 8),
            Text(
              name,
              style: MonniTypography.brandWordmark.copyWith(
                color: colors.text.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
