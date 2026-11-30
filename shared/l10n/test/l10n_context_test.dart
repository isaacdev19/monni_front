import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';

void main() {
  test('Spanish is the only supported locale', () {
    expect(AppLocalizations.supportedLocales, [const Locale('es')]);
  });

  testWidgets('context.l10n gives the Spanish strings', (tester) async {
    late AppLocalizations l10n;
    late Locale locale;
    late MaterialLocalizations material;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // A device in English still gets Spanish.
        locale: const Locale('en', 'US'),
        home: Builder(
          builder: (context) {
            l10n = context.l10n;
            locale = Localizations.localeOf(context);
            material = MaterialLocalizations.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(locale, const Locale('es'));
    expect(l10n.localeName, 'es');
    expect(l10n.shellNavHome, 'Inicio');
    // Material's own strings come in Spanish too.
    expect(material.backButtonTooltip, 'Atrás');
  });
}
