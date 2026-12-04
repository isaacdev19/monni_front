import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// When an upcoming fixed payment is due. Each one changes the date of a
/// [MonniBillCard].
enum MonniBillStatus {
  /// Due later this month: gray date.
  upcoming,

  /// Due today: dark date.
  dueToday,

  /// Past its day and not paid: dark red date and a coral border. The date
  /// itself says so («Venció 05 Nov»), not only the color.
  overdue,
}

/// Small card of an upcoming fixed payment (Figma «Bill card», 9:113, and
/// the Inicio states in 52:1437): category tile, date, name and amount.
///
/// Screen readers hear the card as one [semanticLabel]. With [onTap] it is
/// a button with [semanticHint].
class MonniBillCard extends StatelessWidget {
  /// Creates the card.
  const MonniBillCard({
    required this.name,
    required this.glyph,
    required this.tone,
    required this.dateLabel,
    required this.amount,
    required this.status,
    required this.semanticLabel,
    this.semanticHint,
    this.onTap,
    super.key,
  });

  /// Name of the payment, e.g. «Arriendo». Two lines at most.
  final String name;

  /// Icon of its category.
  final MonniIconGlyph glyph;

  /// Color of its category.
  final MonniCategoryTone tone;

  /// When it is due, e.g. «05 Nov», «Vence hoy» or «Venció 05 Nov». It
  /// wraps beside the tile, never over it.
  final String dateLabel;

  /// Amount, already formatted, e.g. «$ 1.250.000». Never cut: it shrinks.
  final String amount;

  /// When it is due.
  final MonniBillStatus status;

  /// What screen readers hear, e.g. «Arriendo, vencido el 5 de noviembre,
  /// $ 1.250.000».
  final String semanticLabel;

  /// What screen readers say a tap does, e.g. «Confirmar pago».
  final String? semanticHint;

  /// Called by a tap on the card. `null` makes it static.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final overdue = status == MonniBillStatus.overdue;
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: overdue ? colors.brand.coral : colors.border.card,
        ),
        boxShadow: MonniShadowTheme.of(context).card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MonniCategoryTile(glyph: glyph, tone: tone),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  dateLabel,
                  textAlign: TextAlign.end,
                  style: _dateStyle(colors),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: MonniTypography.titleSmall.copyWith(
              color: colors.text.primary,
            ),
          ),
          const SizedBox(height: 3),
          MonniFittedText(
            amount,
            style: MonniTypography.amountBill.copyWith(
              color: colors.text.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: semanticLabel,
      button: onTap != null,
      hint: onTap == null ? null : semanticHint,
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null
          ? card
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: card,
            ),
    );
  }

  TextStyle _dateStyle(MonniColors colors) => switch (status) {
    MonniBillStatus.upcoming => MonniTypography.label3xs.copyWith(
      color: colors.text.tertiary,
    ),
    MonniBillStatus.dueToday => MonniTypography.label3xs.copyWith(
      color: colors.text.primary,
    ),
    MonniBillStatus.overdue => MonniTypography.label3xs.copyWith(
      color: colors.status.dangerText,
    ),
  };
}
