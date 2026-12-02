import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A button that opens the sheet and records what it answered.
Future<List<bool>> _pumpOpener(WidgetTester tester) async {
  final answers = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async => answers.add(
                await MonniConfirmSheet.show(
                  context,
                  title: '¿Descartar los cambios?',
                  message: 'Lo que escribiste se pierde.',
                  confirmLabel: 'Descartar',
                  cancelLabel: 'Seguir editando',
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

void main() {
  const colors = MonniColors.light;

  testWidgets('shows the question, the message, the green button and the '
      'text action', (tester) async {
    await _pumpOpener(tester);

    expect(find.byType(MonniBottomSheet), findsOneWidget);
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    expect(find.text('Lo que escribiste se pierde.'), findsOneWidget);
    expect(
      tester.widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton)).label,
      'Descartar',
    );
    expect(
      tester.widget<Text>(find.text('Seguir editando')).style!.color,
      colors.brand.green,
    );
  });

  testWidgets('the green button answers yes', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();

    expect(answers, [true]);
    expect(find.byType(MonniConfirmSheet), findsNothing);
  });

  testWidgets('the text action answers no', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tap(find.text('Seguir editando'));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('closing it any other way is a no', (tester) async {
    final answers = await _pumpOpener(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('screen readers hear both actions as buttons', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpOpener(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Seguir editando')),
      isSemantics(isButton: true),
    );
    handle.dispose();
  });
}
