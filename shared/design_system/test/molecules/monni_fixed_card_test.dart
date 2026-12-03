import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

MonniFixedCard _card({
  MonniFixedCardStatus status = MonniFixedCardStatus.pending,
  String name = 'Arriendo',
  String detail = 'Vence el 5 de noviembre',
  String amount = r'$ 1.250.000',
  VoidCallback? onMarkPaid,
  VoidCallback? onUndo,
  VoidCallback? onTap,
  String? statusSemanticLabel,
}) => MonniFixedCard(
  name: name,
  glyph: MonniIconGlyph.house,
  tone: MonniCategoryTone.lilac,
  detail: detail,
  amount: amount,
  status: status,
  markPaidLabel: 'Marcar pagado',
  paidLabel: 'Pagado',
  undoLabel: 'Deshacer',
  onMarkPaid: onMarkPaid,
  onUndo: onUndo,
  statusSemanticLabel: statusSemanticLabel,
  markPaidSemanticLabel: 'Marcar pagado: $name',
  undoSemanticLabel: 'Deshacer pago: $name',
  onTap: onTap,
  tapSemanticHint: 'Editar',
);

Future<void> _pump(WidgetTester tester, Widget card, {double width = 346}) =>
    pumpThemed(tester, SizedBox(width: width, child: card));

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

void main() {
  testWidgets('pending: gray detail, amount and «Marcar pagado» that taps', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, _card(onMarkPaid: () => taps++));

    expect(find.byType(MonniCategoryTile), findsOneWidget);
    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.text(r'$ 1.250.000'), findsOneWidget);
    final detail = _style(tester, 'Vence el 5 de noviembre');
    expect(detail.color, _colors.text.secondary);
    expect(detail.fontWeight, FontWeight.w400);
    expect(find.text('Deshacer'), findsNothing);
    expect(find.text('Pagado'), findsNothing);
    final button = _style(tester, 'Marcar pagado');
    expect(button.color, _colors.brand.green);
    expect(
      contrastRatio(_colors.brand.green, _colors.tone.green.bg),
      greaterThanOrEqualTo(4.5),
    );

    await tester.tap(find.text('Marcar pagado'));
    expect(taps, 1);
  });

  testWidgets('due today: dark, bold detail', (tester) async {
    await _pump(
      tester,
      _card(status: MonniFixedCardStatus.dueToday, detail: 'Vence hoy'),
    );

    final detail = _style(tester, 'Vence hoy');
    expect(detail.color, _colors.text.primary);
    expect(detail.fontWeight, FontWeight.w600);
    expect(find.text('Marcar pagado'), findsOneWidget);
  });

  testWidgets('overdue: dark red, bold detail that reads on white', (
    tester,
  ) async {
    await _pump(
      tester,
      _card(
        status: MonniFixedCardStatus.overdue,
        detail: 'Venció el 5 de noviembre',
      ),
    );

    final detail = _style(tester, 'Venció el 5 de noviembre');
    expect(detail.color, _colors.status.dangerText);
    expect(detail.fontWeight, FontWeight.w600);
    expect(
      contrastRatio(_colors.status.dangerText, _colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(find.text('Marcar pagado'), findsOneWidget);
  });

  testWidgets('paid: the «Pagado» label and «Deshacer» that taps', (
    tester,
  ) async {
    var undos = 0;
    await _pump(
      tester,
      _card(
        status: MonniFixedCardStatus.paid,
        detail: 'Pagado el 3 de noviembre',
        onUndo: () => undos++,
      ),
    );

    expect(find.text('Pagado'), findsOneWidget);
    expect(find.text('Marcar pagado'), findsNothing);
    expect(_style(tester, 'Deshacer').color, _colors.text.icon);
    expect(
      _style(tester, 'Pagado el 3 de noviembre').color,
      _colors.text.secondary,
    );

    await tester.tap(find.text('Deshacer'));
    expect(undos, 1);
    // The label is not a button.
    await tester.tap(find.text('Pagado'));
    expect(undos, 1);
  });

  testWidgets('screen readers hear the card as one sentence and each action '
      'with the name', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _card(
        status: MonniFixedCardStatus.overdue,
        detail: 'Venció el 5 de noviembre',
        statusSemanticLabel: 'Vencido',
        onMarkPaid: () {},
      ),
    );

    expect(
      find.bySemanticsLabel(
        r'Arriendo, Vencido, Venció el 5 de noviembre, $ 1.250.000',
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Marcar pagado: Arriendo')),
      isSemantics(
        label: 'Marcar pagado: Arriendo',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('paid: «Deshacer pago: Arriendo» and no extra «Pagado» node', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _card(
        status: MonniFixedCardStatus.paid,
        detail: 'Pagado el 3 de noviembre',
        statusSemanticLabel: 'Pagado',
        onUndo: () {},
      ),
    );

    expect(find.bySemanticsLabel('Deshacer pago: Arriendo'), findsOneWidget);
    expect(find.bySemanticsLabel('Pagado'), findsNothing);
    handle.dispose();
  });

  testWidgets('null callbacks disable the actions', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _card());

    expect(
      tester.getSemantics(find.bySemanticsLabel('Marcar pagado: Arriendo')),
      isSemantics(
        label: 'Marcar pagado: Arriendo',
        isButton: true,
        hasEnabledState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a long name wraps and a huge amount shrinks, at 200 % on a '
      '320 px phone', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const name = 'Medicina prepagada familiar completa con odontología';

    await _pump(
      tester,
      width: 276,
      _card(
        status: MonniFixedCardStatus.paid,
        name: name,
        detail: 'Pagado el 30 de noviembre',
        amount: r'$ 123.456.789.012',
        onUndo: () {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.text(name)).maxLines, isNull);
    final amount = tester.widget<Text>(find.text(r'$ 123.456.789.012'));
    expect(amount.style!.fontSize, lessThan(13));
    expect(amount.style!.fontSize, greaterThanOrEqualTo(11));
  });

  testWidgets('onTap: a tap on the card calls it, the action keeps its own', (
    tester,
  ) async {
    var cardTaps = 0;
    var markTaps = 0;
    await _pump(
      tester,
      _card(onTap: () => cardTaps++, onMarkPaid: () => markTaps++),
    );

    await tester.tap(find.text('Arriendo'));
    await tester.tap(find.byType(MonniCategoryTile));
    await tester.tap(find.text('Marcar pagado'));

    expect(cardTaps, 2);
    expect(markTaps, 1);
  });

  testWidgets('onTap: screen readers hear the sentence as a button that '
      'edits', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await _pump(tester, _card(onTap: () => taps++));

    final sentence = find.bySemanticsLabel(RegExp('^Arriendo, '));
    expect(
      tester.getSemantics(sentence),
      isSemantics(isButton: true, hint: 'Editar', hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel(RegExp('^Arriendo, ')));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('without onTap the sentence is not a button', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _card());

    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Arriendo, '))),
      isSemantics(isButton: false, hint: '', hasTapAction: false),
    );
    handle.dispose();
  });
}
