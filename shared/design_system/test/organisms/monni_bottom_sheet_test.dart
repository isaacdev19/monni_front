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
}
