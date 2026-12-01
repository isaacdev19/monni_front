import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:flutter/material.dart';

/// White card that stacks form rows with dividers between them (Figma
/// "Formulario").
class MonniFormCard extends StatelessWidget {
  /// Creates the card with [rows].
  const MonniFormCard({required this.rows, super.key});

  /// The rows, top to bottom: `MonniFormRow`, `MonniNoteField` or similar.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border.card),
      ),
      child: Material(
        type: MaterialType.transparency,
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
      ),
    );
  }
}
