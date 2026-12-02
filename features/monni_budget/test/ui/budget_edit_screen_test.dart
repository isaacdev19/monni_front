import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';

void main() {
  testWidgets('placeholder: «Editar topes» with «Cancelar» next to the title', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var cancelled = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MonniTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BudgetEditScreen(onCancel: () => cancelled++),
      ),
    );

    expect(find.text('Editar topes'), findsOneWidget);
    final title = tester.getRect(find.text('Editar topes'));
    final cancel = tester.getRect(find.text('Cancelar'));
    // On the title's line, not at the bottom of the screen.
    expect(cancel.top, lessThan(title.bottom));
    expect(cancel.bottom, greaterThan(title.top));

    await tester.tap(find.text('Cancelar'));
    expect(cancelled, 1);
  });
}
