import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Holds the switch like a feature screen would.
class _Host extends StatefulWidget {
  const _Host({this.onConfirm, this.isSaving = false, this.errorText});

  final VoidCallback? onConfirm;
  final bool isSaving;
  final String? errorText;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final _controller = TextEditingController(text: '1.300.000');
  bool _changed = false;
  int closes = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniConfirmPaymentSheet(
    overline: 'Confirmar pago de',
    title: 'Arriendo',
    usualLabel: 'Valor habitual',
    usualAmount: r'$ 1.250.000',
    changedLabel: '¿El valor cambió este mes?',
    changedHelp: 'El cambio se aplicará solo a noviembre.',
    changed: _changed,
    onChangedToggle: (value) => setState(() => _changed = value),
    amountField: MonniAmountBox(
      label: 'Valor pagado este mes',
      currencySymbol: r'$',
      controller: _controller,
      helper: r'Tu valor habitual seguirá siendo $ 1.250.000.',
    ),
    confirmLabel: 'Confirmar pago',
    onConfirm: widget.onConfirm,
    isSaving: widget.isSaving,
    errorText: widget.errorText,
    closeLabel: 'Cerrar',
    onClose: () => closes++,
  );
}

Future<void> _pump(WidgetTester tester, Widget host) async {
  tester.view
    ..physicalSize = const Size(390, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      home: Scaffold(
        body: Align(alignment: Alignment.bottomCenter, child: host),
      ),
    ),
  );
}

void main() {
  testWidgets('not adjusted: usual amount, switch off, no field, a check '
      'button', (tester) async {
    var confirms = 0;
    await _pump(tester, _Host(onConfirm: () => confirms++));

    expect(find.text('Confirmar pago de'), findsOneWidget);
    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.text('Valor habitual'), findsOneWidget);
    expect(find.text(r'$ 1.250.000'), findsOneWidget);
    expect(tester.widget<MonniSwitch>(find.byType(MonniSwitch)).value, false);
    expect(find.byType(MonniAmountBox), findsNothing);
    final button = tester.widget<MonniPrimaryButton>(
      find.byType(MonniPrimaryButton),
    );
    expect(button.label, 'Confirmar pago');
    expect(button.glyph, MonniIconGlyph.check);

    // The usual amount is painted at the right edge of its strip (16 px
    // in), not just laid out in a box that reaches it.
    final strip = tester.getRect(
      find
          .ancestor(
            of: find.text('Valor habitual'),
            matching: find.byType(Container),
          )
          .first,
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(r'$ 1.250.000'),
    );
    final glyphs = paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 11),
    );
    final glyphsRight = paragraph
        .localToGlobal(Offset(glyphs.last.right, 0))
        .dx;
    expect(glyphsRight, closeTo(strip.right - 16, 0.5));

    await tester.tap(find.byType(MonniPrimaryButton));
    expect(confirms, 1);
  });

  testWidgets('adjusted: the switch shows the field with its helper', (
    tester,
  ) async {
    await _pump(tester, _Host(onConfirm: () {}));

    await tester.tap(find.byType(MonniSwitch));
    await tester.pumpAndSettle();

    expect(tester.widget<MonniSwitch>(find.byType(MonniSwitch)).value, true);
    expect(find.byType(MonniAmountBox), findsOneWidget);
    expect(find.text('1.300.000'), findsOneWidget);
    expect(
      find.text(r'Tu valor habitual seguirá siendo $ 1.250.000.'),
      findsOneWidget,
    );
    expect(
      tester.getRect(find.byType(MonniAmountBox)).bottom,
      lessThan(tester.getRect(find.byType(MonniPrimaryButton)).top),
    );
  });

  testWidgets('a null onConfirm disables the button', (tester) async {
    await _pump(tester, const _Host());

    expect(
      tester
          .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('saving: spinner on the button and the switch is locked', (
    tester,
  ) async {
    await _pump(tester, _Host(onConfirm: () {}, isSaving: true));

    expect(
      tester
          .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
          .isLoading,
      true,
    );
    expect(
      tester.widget<MonniSwitch>(find.byType(MonniSwitch)).onChanged,
      isNull,
    );
  });

  testWidgets('the x closes', (tester) async {
    await _pump(tester, _Host(onConfirm: () {}));

    await tester.tap(find.bySemanticsLabel('Cerrar'));
    final state = tester.state<_HostState>(find.byType(_Host));
    expect(state.closes, 1);
  });

  testWidgets('screen readers hear the usual amount together and the switch '
      'with its question', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _Host(onConfirm: () {}));

    expect(
      find.bySemanticsLabel('Valor habitual\n\$ 1.250.000'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '¿El valor cambió este mes? El cambio se aplicará solo a noviembre.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('adjusted fits at 200 % on a 320 px phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: MonniTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: _Host(onConfirm: () {}),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(MonniSwitch));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a save error shows over the button, red and read at once', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _Host(
        onConfirm: () {},
        errorText: 'No se pudo marcar como pagado. Intenta de nuevo.',
      ),
    );

    final error = find.text('No se pudo marcar como pagado. Intenta de nuevo.');
    expect(
      tester.widget<Text>(error).style!.color,
      MonniColors.light.status.dangerText,
    );
    expect(
      tester.getRect(error).bottom,
      lessThan(tester.getRect(find.byType(MonniPrimaryButton)).top),
    );
    expect(
      tester.getSemantics(error),
      isSemantics(
        label: 'No se pudo marcar como pagado. Intenta de nuevo.',
        isLiveRegion: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('no save error, no text', (tester) async {
    await _pump(tester, _Host(onConfirm: () {}));

    expect(find.textContaining('No se pudo'), findsNothing);
  });

  testWidgets('in a short space the fields scroll and the button stays in '
      'view', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 380)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: MonniTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: _Host(onConfirm: () {}),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(MonniSwitch));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final button = tester.getRect(find.byType(MonniPrimaryButton));
    expect(button.bottom, lessThanOrEqualTo(380));
    expect(find.byType(MonniPrimaryButton).hitTestable(), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
