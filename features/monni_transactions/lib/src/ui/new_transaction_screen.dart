import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// Register-transaction screen. Empty for now: it only shows its title.
///
/// Full screen, without the bottom nav; the app bar shows the back button.
class NewTransactionScreen extends StatelessWidget {
  /// Creates the screen.
  const NewTransactionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.transactionsNewScreenTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
