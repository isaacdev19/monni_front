import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Green band that tells the user something went well, with a check, a
/// title and a description, e.g. «Copiamos tu presupuesto de noviembre»
/// (Figma «Aviso · presupuesto copiado», 47:1131).
class MonniNotice extends StatelessWidget {
  /// Creates the notice.
  const MonniNotice({
    required this.title,
    required this.description,
    super.key,
  });

  /// First line, in bold.
  final String title;

  /// What it means or what to do next. It wraps.
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.brand.greenSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonniIcon(
                MonniIconGlyph.check,
                size: 18,
                color: colors.brand.green,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: MonniTypography.labelMd.copyWith(
                        fontSize: 13,
                        height: 1.3,
                        color: colors.text.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: MonniTypography.bodySm.copyWith(
                        height: 1.3,
                        color: colors.text.icon,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
