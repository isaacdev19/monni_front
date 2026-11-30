import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_transactions/monni_transactions.dart';

void main() {
  testWidgets('shows its title from the ARB', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NewTransactionScreen(),
      ),
    );

    final l10n = lookupAppLocalizations(const Locale('es'));
    expect(l10n.transactionsNewScreenTitle, 'Registrar movimiento');
    expect(find.text(l10n.transactionsNewScreenTitle), findsOneWidget);
  });
}
