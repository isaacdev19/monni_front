import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// Budget tab. Empty for now: it only shows its title.
class BudgetScreen extends StatelessWidget {
  /// Creates the screen.
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.budgetScreenTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
      ),
    );
  }
}
