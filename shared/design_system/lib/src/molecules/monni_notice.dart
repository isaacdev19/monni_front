import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Look of a [MonniNotice].
enum MonniNoticeVariant {
  /// Green-soft band with a bare check (Figma 47:1131).
  soft,

  /// White card with a border and the check in a green-soft well, e.g.
  /// «Todo al día» on Inicio (Figma 52:1651).
  card,
}

/// Tells the user something went well, with a check, a title and a
/// description, e.g. «Copiamos tu presupuesto de noviembre» (Figma «Aviso ·
/// presupuesto copiado», 47:1131) or «Todo al día» ([MonniNoticeVariant.card]).
class MonniNotice extends StatelessWidget {
  /// Creates the notice.
  const MonniNotice({
    required this.title,
    required this.description,
    this.variant = MonniNoticeVariant.soft,
    super.key,
  });

  /// First line, in bold.
  final String title;

  /// What it means or what to do next. It wraps.
  final String description;

  /// Band or card.
  final MonniNoticeVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final card = variant == MonniNoticeVariant.card;
    final check = MonniIcon(
      MonniIconGlyph.check,
      size: card ? 19 : 18,
      color: colors.brand.green,
    );
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: card ? colors.bg.surface : colors.brand.greenSoft,
          borderRadius: BorderRadius.circular(card ? 18 : 16),
          border: card ? Border.all(color: colors.border.card) : null,
        ),
        child: Padding(
          padding: card
              ? const EdgeInsets.all(14)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: card
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              if (card)
                Container(
                  width: 37,
                  height: 37,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.brand.greenSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: check,
                )
              else
                check,
              SizedBox(width: card ? 12 : 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: card
                          ? MonniTypography.titleSmall.copyWith(
                              color: colors.text.primary,
                            )
                          : MonniTypography.labelMd.copyWith(
                              fontSize: 13,
                              height: 1.3,
                              color: colors.text.primary,
                            ),
                    ),
                    SizedBox(height: card ? 3 : 2),
                    Text(
                      description,
                      style: MonniTypography.bodySm.copyWith(
                        height: 1.3,
                        color: card ? colors.text.secondary : colors.text.icon,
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
