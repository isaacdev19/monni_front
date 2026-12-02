import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// «Editar topes». A placeholder until its card (10 Dec): it shows the
/// title and «Cancelar», so «Editar» and «Crear presupuesto» already lead
/// somewhere.
class BudgetEditScreen extends StatelessWidget {
  /// Creates the screen.
  const BudgetEditScreen({required this.onCancel, super.key});

  /// Called by «Cancelar»; `app` goes back.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
          // In a column the header takes only its height, so «Cancelar»
          // stays next to the title.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonniPageHeader(
                overline: l10n.budgetScreenTitle,
                title: l10n.budgetEditTitle,
                trailingActionLabel: l10n.budgetEditCancel,
                onTrailingAction: onCancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
