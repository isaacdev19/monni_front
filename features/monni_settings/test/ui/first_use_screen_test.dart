import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_settings/monni_settings.dart';

const _step1 = [
  'Te damos la bienvenida a monni',
  'Registra lo que gastas y lo que ganas, y mira cuánto te queda cada mes.',
  'Empezar',
];
const _step2 = [
  'Así funciona',
  'Registra cada compra',
  'Anótala el día que la haces, con su categoría.',
  'Pon un tope por categoría',
  'Te avisamos dentro de la app cuando te acercas al límite.',
  'Marca tus gastos fijos',
  'Arriendo, servicios y suscripciones: márcalos como pagados cada mes.',
  'Siguiente',
];
const _cardRule =
    'Registra cada compra el día que la haces, aunque la pagues con tarjeta. '
    'No registres el pago de la factura de la tarjeta: ese dinero ya lo '
    'contaste y se duplicaría.';
const _step3 = [
  'Si pagas con tarjeta de crédito',
  _cardRule,
  'Compra de \$ 200.000 con tarjeta',
  'Regístrala hoy, en su categoría.',
  'Pago de la factura de la tarjeta',
  'No lo registres: contarías la compra dos veces.',
  'Entendido',
];

final class _Calls {
  int finished = 0;
}

Future<_Calls> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: FirstUseScreen(onFinished: () => calls.finished++),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

Future<void> _press(WidgetTester tester) async {
  await tester.tap(find.byType(MonniPrimaryButton));
  await tester.pumpAndSettle();
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void _expectStep(WidgetTester tester, int index) {
  for (final text in [_step1, _step2, _step3][index]) {
    expect(find.text(text), findsOneWidget, reason: text);
  }
  final dots = tester.widget<MonniPageDots>(find.byType(MonniPageDots));
  expect(dots.count, 3);
  expect(dots.current, index);
  expect(dots.semanticLabel, 'Paso ${index + 1} de 3');
  expect(find.text('Saltar'), findsNothing);
}

void main() {
  testWidgets('the button goes through the three steps and then finishes', (
    tester,
  ) async {
    final calls = await _pump(tester);

    _expectStep(tester, 0);
    await _press(tester);
    _expectStep(tester, 1);
    await _press(tester);
    _expectStep(tester, 2);
    expect(calls.finished, 0);
    await _press(tester);
    expect(calls.finished, 1);
  });

  testWidgets('a double tap advances one step', (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.pumpAndSettle();

    _expectStep(tester, 1);
  });

  testWidgets('a double tap on the last step finishes once', (tester) async {
    final calls = await _pump(tester);
    await _press(tester);
    await _press(tester);

    await _press(tester);
    await _press(tester);

    expect(calls.finished, 1);
  });

  testWidgets('back goes to the previous step and leaves the app on the '
      'first', (tester) async {
    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final calls = await _pump(tester);
    await _press(tester);
    await _press(tester);

    await _systemBack(tester);
    _expectStep(tester, 1);
    await _systemBack(tester);
    _expectStep(tester, 0);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));

    await _systemBack(tester);
    expect(platformCalls, contains('SystemNavigator.pop'));
    expect(calls.finished, 0);
  });

  testWidgets('on a small phone at 200 % it scrolls and the button stays', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, size: const Size(320, 568));

    for (final last in [_step1[1], _step2[6], _step3[5]]) {
      expect(tester.takeException(), isNull);
      // A step opens at its top, even after scrolling the one before.
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.pixels, 0);
      expect(
        tester.getBottomLeft(find.byType(MonniPrimaryButton)).dy,
        lessThanOrEqualTo(568 - 32),
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text(last)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(MonniPageDots)).dy),
      );
      await _press(tester);
    }
  });
}
