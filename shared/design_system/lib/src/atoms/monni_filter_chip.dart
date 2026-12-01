import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Fill of a [MonniFilterChip] when it is selected (Figma "Activo",
/// "Activo gasto" and "Activo ingreso").
enum MonniFilterChipTone {
  /// `brand/green`, e.g. "Todos".
  neutral,

  /// `status/expense`, e.g. "Gastos".
  expense,

  /// `status/income`, e.g. "Ingresos".
  income,
}

/// Pill that filters a list, such as "Todos", "Gastos" or "Ingresos"
/// (Figma "Filter chip").
class MonniFilterChip extends StatelessWidget {
  /// Creates the chip.
  const MonniFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.tone = MonniFilterChipTone.neutral,
    super.key,
  });

  /// Chip text. The caller passes it.
  final String label;

  /// Whether this filter is the active one.
  final bool selected;

  /// Fill when [selected].
  final MonniFilterChipTone tone;

  /// Called on tap.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final fill = !selected
        ? colors.bg.surface
        : switch (tone) {
            MonniFilterChipTone.neutral => colors.brand.green,
            MonniFilterChipTone.expense => colors.status.expense,
            MonniFilterChipTone.income => colors.status.income,
          };
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? fill : colors.border.control),
          ),
          child: Text(
            label,
            style: MonniTypography.labelXs.copyWith(
              color: selected ? colors.text.inverse : colors.text.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
