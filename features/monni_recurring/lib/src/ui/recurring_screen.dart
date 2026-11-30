import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// Recurring items tab. Empty for now: it only shows its title.
class RecurringScreen extends StatelessWidget {
  /// Creates the screen.
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            context.l10n.recurringScreenTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
      ),
    );
  }
}
