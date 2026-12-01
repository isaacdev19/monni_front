import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:flutter/material.dart';

/// White card that groups rows, such as the movements of a day, with
/// inset dividers between them (Figma "Tarjeta" on Movimientos).
class MonniListCard extends StatelessWidget {
  /// Creates the card with [rows].
  const MonniListCard({required this.rows, super.key});

  /// The rows, top to bottom, usually `MonniMovementRow` with card
  /// spacing.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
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
            if (index > 0)
              Divider(height: 1, thickness: 1, color: colors.border.divider),
            row,
          ],
        ],
      ),
    );
  }
}
