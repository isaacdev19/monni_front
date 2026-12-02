import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// «Nuevo gasto fijo». For now only its header and a short text: the form
/// arrives with its own card. It keeps `/recurring/new` from breaking.
class RecurringNewScreen extends StatelessWidget {
  /// Creates the screen.
  const RecurringNewScreen({required this.onDone, super.key});

  /// Called by «Cancelar».
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonniPageHeader(
                overline: l10n.recurringNewOverline,
                title: l10n.recurringNewTitle,
                trailingActionLabel: l10n.recurringNewCancel,
                onTrailingAction: onDone,
              ),
              Text(
                l10n.recurringNewPlaceholder,
                style: MonniTypography.bodyLg.copyWith(
                  color: MonniColors.of(context).text.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
