import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _message = 'Movimiento eliminado';
const _action = 'Deshacer';

/// An app with a button that calls [MonniSnackBar.show].
Future<void> _pumpShow(
  WidgetTester tester, {
  VoidCallback? onAction,
  String? actionLabel = _action,
}) => tester.pumpWidget(
  MaterialApp(
    theme: MonniTheme.light(),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => MonniSnackBar.show(
            ScaffoldMessenger.of(context),
            message: _message,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child: const Text('show'),
        ),
      ),
    ),
  ),
);

Future<void> _show(WidgetTester tester) async {
  await tester.tap(find.text('show'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('message in white Inter 13 semi bold on text/primary', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      MonniSnackBar(message: _message, actionLabel: _action, onAction: () {}),
    );

    const colors = MonniColors.light;
    final message = tester.widget<Text>(find.text(_message)).style!;
    expect(message.color, colors.text.inverse);
    expect(message.fontSize, 13);
    expect(message.fontWeight, FontWeight.w600);
    final action = tester.widget<Text>(find.text(_action)).style!;
    expect(action.color, colors.chart.onGreen);
    expect(action.fontWeight, FontWeight.w700);
    final box = tester.widget<Container>(find.byType(Container).first);
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, colors.text.primary);
    expect(decoration.borderRadius, BorderRadius.circular(16));
  });

  test('both texts reach 4.5:1 on the dark bar', () {
    const colors = MonniColors.light;
    expect(
      contrastRatio(colors.text.inverse, colors.text.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(colors.chart.onGreen, colors.text.primary),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('is 44 tall, and the action is a button at least 48 wide', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(
      tester,
      // Wide enough for the test font, whose glyphs are as wide as tall.
      SizedBox(
        width: 500,
        child: MonniSnackBar(
          message: _message,
          actionLabel: _action,
          onAction: () {},
        ),
      ),
    );

    expect(tester.getSize(find.byType(MonniSnackBar)).height, 44);
    expect(
      tester.getSemantics(find.text(_action)),
      isSemantics(label: _action, isButton: true),
    );
    final target = find.ancestor(
      of: find.text(_action),
      matching: find.byType(GestureDetector),
    );
    expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(target).height, 44);
    semantics.dispose();
  });

  testWidgets('without an action shows only the message', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(width: 346, child: MonniSnackBar(message: _message)),
    );

    expect(find.text(_message), findsOneWidget);
    expect(find.byType(GestureDetector), findsNothing);
  });

  testWidgets('a long message wraps without overflow at 200 %', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpThemed(
      tester,
      SizedBox(
        width: 276,
        child: MonniSnackBar(
          message: 'No se pudo restaurar el movimiento eliminado',
          actionLabel: _action,
          onAction: () {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('show floats it with the message and the action', (tester) async {
    await _pumpShow(tester, onAction: () {});
    await _show(tester);

    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.behavior, SnackBarBehavior.floating);
    expect(bar.duration, MonniSnackBar.defaultDuration);
    expect(find.text(_message), findsOneWidget);
    expect(find.text(_action), findsOneWidget);
  });

  testWidgets('inside the shown bar the action is its own button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpShow(tester, onAction: () {});
    await _show(tester);

    expect(
      tester.getSemantics(find.text(_action)),
      isSemantics(label: _action, isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text(_message)).label,
      isNot(contains(_action)),
    );
    semantics.dispose();
  });

  testWidgets('the action hides the bar and runs once', (tester) async {
    var taps = 0;
    await _pumpShow(tester, onAction: () => taps++);
    await _show(tester);

    await tester.tap(find.text(_action));
    await tester.pumpAndSettle();

    expect(taps, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('it goes away by itself after the duration', (tester) async {
    await _pumpShow(tester, onAction: () {});
    await _show(tester);

    await tester.pump(MonniSnackBar.defaultDuration);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('showing a new bar replaces the one on screen', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MonniTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => MonniSnackBar.show(
                ScaffoldMessenger.of(context),
                message: 'Aviso ${++count}',
              ),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );
    await _show(tester);
    await _show(tester);

    expect(find.text('Aviso 1'), findsNothing);
    expect(find.text('Aviso 2'), findsOneWidget);
  });
}
