import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_settings/monni_settings.dart';

const _title = '¿Cómo registro mi tarjeta de crédito?';

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCreditCardHelp(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explains the rule and closes with «Entendido»', (tester) async {
    await _open(tester);

    expect(find.text(_title), findsOneWidget);
    expect(
      find.text(
        'Registra cada compra el día que la haces, aunque la pagues con '
        'tarjeta. No registres el pago de la factura de la tarjeta: lo '
        'contarías dos veces.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.byType(MonniBottomSheet), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('the button is reachable on a small phone at 200 %', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Entendido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.byType(MonniBottomSheet), findsNothing);
  });
}
