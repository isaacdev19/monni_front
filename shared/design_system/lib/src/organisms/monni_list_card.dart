import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:flutter/material.dart';

/// Inner space of a [MonniListCard].
enum MonniListCardInset {
  /// 14 × 2: movements of a day (Figma "Tarjeta" on Movimientos).
  list,

  /// 16 × 4: a form of rows, such as the limits in «Editar topes» (Figma
  /// «Lista de topes», 47:1299).
  form,
}

/// White card that groups rows, such as the movements of a day, with
/// inset dividers between them (Figma "Tarjeta" on Movimientos).
class MonniListCard extends StatelessWidget {
  /// Creates the card with [rows].
  const MonniListCard({
    required this.rows,
    this.showDividers = true,
    this.inset = MonniListCardInset.list,
    super.key,
  });

  /// The rows, top to bottom, usually `MonniMovementRow` with card
  /// spacing.
  final List<Widget> rows;

  /// Whether the card draws a divider between rows. Off when the rows draw
  /// their own, like `MonniLimitRow`.
  final bool showDividers;

  /// Inner space.
  final MonniListCardInset inset;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: switch (inset) {
        MonniListCardInset.list => const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 2,
        ),
        MonniListCardInset.form => const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
      },
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border.card),
        boxShadow: MonniShadowTheme.of(context).card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (showDividers && index > 0)
              Divider(height: 1, thickness: 1, color: colors.border.divider),
            row,
          ],
        ],
      ),
    );
  }
}
