import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Color of a movement's amount.
enum MonniAmountTone {
  /// `brand/green`, for money in ("+ $ 3.800.000").
  income,

  /// `text/primary`, for money out ("− $ 185.400"). Not red, as in Figma.
  expense,
}

/// Vertical padding of a [MonniMovementRow].
enum MonniMovementRowSpacing {
  /// 10 px: a plain list on the page background (Inicio).
  list,

  /// 13 px: inside a white list card (Movimientos).
  card,
}

/// A movement: category tile, name, detail and amount (Figma "Movement
/// row").
class MonniMovementRow extends StatelessWidget {
  /// Creates the row.
  const MonniMovementRow({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.glyph,
    required this.tone,
    required this.amountTone,
    this.spacing = MonniMovementRowSpacing.list,
    this.onTap,
    super.key,
  });

  /// Name, e.g. "Mercado".
  final String title;

  /// Detail, e.g. "Alimentación · Hoy" or just "Alimentación".
  final String subtitle;

  /// Amount with its sign, already formatted, e.g. "− $ 185.400". It is
  /// never cut; the title and subtitle give way.
  final String amount;

  /// Category icon.
  final MonniIconGlyph glyph;

  /// Category tone.
  final MonniCategoryTone tone;

  /// Color of [amount].
  final MonniAmountTone amountTone;

  /// Vertical padding.
  final MonniMovementRowSpacing spacing;

  /// Called on tap. Null makes the row static.
  final VoidCallback? onTap;

  /// Largest share of the row width the amount can take.
  static const double maxAmountShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final row = LayoutBuilder(
      builder: (context, constraints) => _row(context, constraints.maxWidth),
    );
    return MergeSemantics(
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: row,
              ),
            ),
    );
  }

  Widget _row(BuildContext context, double rowWidth) {
    final colors = MonniColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: switch (spacing) {
          MonniMovementRowSpacing.list => 10,
          MonniMovementRowSpacing.card => 13,
        },
      ),
      child: Row(
        children: [
          MonniCategoryTile(glyph: glyph, tone: tone),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MonniTypography.titleItem.copyWith(
                    color: colors.text.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MonniTypography.captionMd.copyWith(
                    color: colors.text.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          // At most [maxAmountShare] of the row; a longer amount (or a
          // large font) shrinks it, never below 11 px.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: rowWidth * maxAmountShare),
            child: MonniFittedText(
              amount,
              textAlign: TextAlign.end,
              style: MonniTypography.amountRow.copyWith(
                color: switch (amountTone) {
                  MonniAmountTone.income => colors.brand.green,
                  MonniAmountTone.expense => colors.text.primary,
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
