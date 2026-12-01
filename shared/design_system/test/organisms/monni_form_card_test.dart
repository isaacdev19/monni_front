import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('stacks the rows with a divider between each', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniFormCard(rows: [Text('A'), Text('B'), Text('C')]),
      ),
    );

    expect(find.byType(Divider), findsNWidgets(2));
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniFormCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, MonniColors.light.bg.surface);
    expect(decoration.borderRadius, BorderRadius.circular(20));
    expect(
      (decoration.border! as Border).top.color,
      MonniColors.light.border.card,
    );
  });
}
