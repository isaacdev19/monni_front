import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_recurring/monni_recurring.dart';

void main() {
  testWidgets('shows its title from the ARB', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RecurringScreen(),
      ),
    );

    final l10n = lookupAppLocalizations(const Locale('es'));
    expect(l10n.recurringScreenTitle, 'Gastos fijos');
    expect(find.text(l10n.recurringScreenTitle), findsOneWidget);
  });
}
