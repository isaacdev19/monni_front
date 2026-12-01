import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// The monni logo: a green square with the initial and, next to it, the
/// name (Figma "Marca").
class MonniBrandMark extends StatelessWidget {
  /// Creates the logo for [name]. The caller passes the app name.
  const MonniBrandMark({required this.name, this.showName = true, super.key})
    : assert(name != '', 'The brand name cannot be empty.');

  /// Size of the green square.
  static const double markSize = 30;

  /// App name, e.g. "monni". The mark shows its first letter.
  final String name;

  /// Whether the name shows next to the mark.
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final mark = Container(
      width: markSize,
      height: markSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.brand.green,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        name.characters.first,
        style: MonniTypography.brandMark.copyWith(color: colors.text.inverse),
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
