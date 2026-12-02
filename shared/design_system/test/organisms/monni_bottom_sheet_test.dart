import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('shows a header title over its content, with the sheet look', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const MonniBottomSheet(title: 'Categorías', child: Text('contenido')),
    );

    expect(find.text('contenido'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Categorías')),
      isSemantics(label: 'Categorías', isHeader: true),
    );
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(MonniBottomSheet),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, MonniColors.light.bg.surface);
    expect(decoration.boxShadow, MonniShadowTheme.light.sheet);
    expect(
      decoration.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(27)),
    );
  });

  testWidgets('no overline and no close button by default', (tester) async {
    await pumpThemed(
      tester,
      const MonniBottomSheet(title: 'Categorías', child: Text('contenido')),
    );

    expect(find.byType(MonniIcon), findsNothing);
  });

  testWidgets('overline over the title and a close button on the right', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var closes = 0;
    await pumpThemed(
      tester,
      MonniBottomSheet(
        overline: 'Confirmar pago de',
        title: 'Arriendo',
        closeLabel: 'Cerrar',
        onClose: () => closes++,
        child: const Text('contenido'),
      ),
    );

    final overline = tester.getRect(find.text('Confirmar pago de'));
    final title = tester.getRect(find.text('Arriendo'));
    expect(overline.bottom, lessThanOrEqualTo(title.top));
    expect(
      tester.widget<Text>(find.text('Confirmar pago de')).style!.color,
      MonniColors.light.text.secondary,
    );
    final close = find.bySemanticsLabel('Cerrar');
    expect(
      tester.getSemantics(close),
      isSemantics(label: 'Cerrar', isButton: true, hasTapAction: true),
    );
    expect(tester.getRect(close).left, greaterThan(title.right));
    expect(tester.getSize(close), const Size(35, 35));

    await tester.tap(close);
    expect(closes, 1);
    handle.dispose();
  });
}
