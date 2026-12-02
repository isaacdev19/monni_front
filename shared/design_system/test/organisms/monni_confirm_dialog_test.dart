import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wcag.dart';

const _colors = MonniColors.light;

/// A button that opens the dialog and records what it answered.
Future<List<bool>> _pumpOpener(
  WidgetTester tester, {
  bool destructive = true,
}) async {
  final answers = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async => answers.add(
                await MonniConfirmDialog.show(
                  context,
                  title: '¿Eliminar este gasto fijo?',
                  message:
                      'Dejará de aparecer cada mes. Los pagos que ya '
                      'registraste se conservan en Movimientos.',
                  confirmLabel: 'Eliminar',
                  cancelLabel: 'Cancelar',
                  destructive: destructive,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return answers;
}

Color _fillOf(WidgetTester tester, String label) => tester
    .widget<Material>(
      find
          .ancestor(of: find.text(label), matching: find.byType(Material))
          .first,
    )
    .color!;

void main() {
  testWidgets('title, message and two equal buttons, cancel on the left', (
    tester,
  ) async {
    await _pumpOpener(tester);

    expect(find.text('¿Eliminar este gasto fijo?'), findsOneWidget);
    expect(find.textContaining('Dejará de aparecer'), findsOneWidget);
    final cancel = tester.getRect(
      find
          .ancestor(of: find.text('Cancelar'), matching: find.byType(Material))
          .first,
    );
    final delete = tester.getRect(
      find
          .ancestor(of: find.text('Eliminar'), matching: find.byType(Material))
          .first,
    );
    expect(cancel.left, lessThan(delete.left));
    expect(cancel.width, delete.width);
    expect(cancel.height, greaterThanOrEqualTo(44));
    expect(_fillOf(tester, 'Cancelar'), _colors.bg.sunken);
    expect(
      tester
          .widget<Text>(find.text('¿Eliminar este gasto fijo?'))
          .style!
          .fontSize,
      18,
    );
  });

  testWidgets('destructive: dark red button with white text that reads', (
    tester,
  ) async {
    await _pumpOpener(tester);

    expect(_fillOf(tester, 'Eliminar'), _colors.status.dangerText);
    expect(
      contrastRatio(_colors.text.inverse, _colors.status.dangerText),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('not destructive: green button', (tester) async {
    await _pumpOpener(tester, destructive: false);

    expect(_fillOf(tester, 'Eliminar'), _colors.brand.green);
  });

  testWidgets('«Eliminar» answers yes', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(answers, [true]);
    expect(find.byType(MonniConfirmDialog), findsNothing);
  });

  testWidgets('«Cancelar» answers no', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('tapping outside is a no', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('screen readers hear a header and two buttons', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpOpener(tester);

    expect(
      tester.getSemantics(find.text('¿Eliminar este gasto fijo?')),
      isSemantics(label: '¿Eliminar este gasto fijo?', isHeader: true),
    );
    for (final label in ['Cancelar', 'Eliminar']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    handle.dispose();
  });

  testWidgets('fits at 200 % on a 320 px phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pumpOpener(tester);

    expect(tester.takeException(), isNull);
  });
}
