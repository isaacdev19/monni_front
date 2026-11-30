import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_home/monni_home.dart';

void main() {
  testWidgets('shows its title from the ARB', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeScreen(),
      ),
    );

    final l10n = lookupAppLocalizations(const Locale('es'));
    expect(l10n.homeScreenTitle, 'Inicio');
    expect(find.text(l10n.homeScreenTitle), findsOneWidget);
  });
}
