import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);
const _money = MoneyFormat();

/// The real repository, counting saves; [failWith] makes them fail.
final class _Budgets implements BudgetRepository {
  _Budgets(this._real);

  final DriftBudgetRepository _real;
  final List<Map<String, Money?>> saved = [];
  Exception? failWith;

  @override
  Future<void> saveLimits(YearMonth month, Map<String, Money?> limits) async {
    saved.add(limits);
    if (failWith case final error?) throw error;
    await _real.saveLimits(month, limits);
  }

  @override
  Stream<List<BudgetLimit>> watchMonth(YearMonth month) =>
      _real.watchMonth(month);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Harness {
  _Harness(this.categories, this.real, this.budgets);

  final DriftCategoryRepository categories;
  final DriftBudgetRepository real;
  final _Budgets budgets;
  final Map<String, Category> byName = {};
  int done = 0;

  Future<Map<String, int>> limits() async => {
    for (final limit in await real.watchMonth(_nov).first)
      byName.entries.firstWhere((e) => e.value.id == limit.categoryId).key:
          limit.limit.pesos,
  };
}

Future<_Harness> _pump(
  WidgetTester tester, {
  bool figmaLimits = true,
  Size size = const Size(390, 1100),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = openTestDatabase();
  final clock = steppingClock();
  final categories = DriftCategoryRepository(db, now: clock);
  final real = DriftBudgetRepository(db, categories: categories, now: clock);
  final harness = _Harness(categories, real, _Budgets(real));
  await tester.runAsync(() async {
    for (final (name, icon) in [
      ('Alimentación', CategoryIcon.cart),
      ('Transporte', CategoryIcon.car),
      ('Ocio y salidas', CategoryIcon.coffee),
      ('Hogar', CategoryIcon.house),
      ('Educación', CategoryIcon.book),
      ('Salud', CategoryIcon.heart),
      ('Viejo', CategoryIcon.receipt),
    ]) {
      harness.byName[name] = await categories.create(
        name: name,
        kind: EntryKind.expense,
        icon: icon,
      );
    }
    await categories.archive(harness.byName['Viejo']!.id);
    if (figmaLimits) {
      for (final (name, pesos) in [
        ('Alimentación', 650000),
        ('Transporte', 300000),
        ('Ocio y salidas', 350000),
        ('Hogar', 800000),
        ('Educación', 400000),
      ]) {
        await real.setLimit(_nov, harness.byName[name]!.id, Money(pesos));
      }
    }
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BudgetEditScreen(
        budgets: harness.budgets,
        categories: categories,
        onDone: () => harness.done++,
        today: () => LocalDate(2026, 11, 15),
      ),
    ),
  );
  await _settle(tester);
  return harness;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Lets a save reach the database. No pumpAndSettle: the button keeps its
/// spinner because, here, nothing closes the screen after saving.
Future<void> _settleSave(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

Finder _field(String name) => find.descendant(
  of: find.widgetWithText(MonniLimitRow, name),
  matching: find.byType(TextField),
);

Future<void> _type(WidgetTester tester, String name, String text) async {
  await tester.enterText(_field(name), text);
  await tester.pump();
}

String? _error(WidgetTester tester, String name) => tester
    .widget<MonniLimitRow>(find.widgetWithText(MonniLimitRow, name))
    .errorText;

String _total(WidgetTester tester) =>
    tester.widget<MonniTotalRow>(find.byType(MonniTotalRow)).value;

bool _saveEnabled(WidgetTester tester) =>
    tester
        .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
        .onPressed !=
    null;

void main() {
  testWidgets('one row per active expense category, in order, with its '
      'limit; the total and the help', (tester) async {
    await _pump(tester);

    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('Editar topes'), findsOneWidget);
    expect(
      tester
          .widgetList<MonniLimitRow>(find.byType(MonniLimitRow))
          .map((r) => (r.name, r.controller.text)),
      [
        ('Alimentación', '650.000'),
        ('Transporte', '300.000'),
        ('Ocio y salidas', '350.000'),
        ('Hogar', '800.000'),
        ('Educación', '400.000'),
        ('Salud', ''),
      ],
    );
    expect(find.text('Viejo'), findsNothing);
    expect(find.text('Sin tope'), findsOneWidget);
    expect(_total(tester), _money.format(const Money(2500000)));
    expect(
      find.text(
        'Deja el campo vacío si no quieres ponerle tope a una categoría.',
      ),
      findsOneWidget,
    );
    expect(_saveEnabled(tester), isFalse);
  });

  testWidgets('typing updates the total at once', (tester) async {
    await _pump(tester);

    await _type(tester, 'Transporte', '400000');

    expect(
      tester.widget<TextField>(_field('Transporte')).controller!.text,
      '400.000',
    );
    expect(_total(tester), _money.format(const Money(2600000)));
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('0 shows «Escribe un monto mayor a 0» and turns saving off '
      'until fixed', (tester) async {
    await _pump(tester);

    await _type(tester, 'Transporte', '0');

    expect(_error(tester, 'Transporte'), 'Escribe un monto mayor a 0');
    expect(find.text('Escribe un monto mayor a 0'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await _type(tester, 'Transporte', '350000');
    expect(_error(tester, 'Transporte'), isNull);
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('letters pasted into a field are ignored', (tester) async {
    await _pump(tester);

    await _type(tester, 'Transporte', 'abc');

    expect(
      tester.widget<TextField>(_field('Transporte')).controller!.text,
      '300.000',
    );
  });

  testWidgets('saving sends only the changes and leaves; emptying a field '
      'removes its limit', (tester) async {
    final harness = await _pump(tester);
    await _type(tester, 'Transporte', '400000');
    await _type(tester, 'Hogar', '');
    await _type(tester, 'Salud', '85000');
    expect(find.text('Sin tope'), findsOneWidget);

    await tester.tap(find.byType(MonniPrimaryButton));
    await _settleSave(tester);

    expect(harness.budgets.saved, hasLength(1));
    expect(harness.budgets.saved.single, {
      harness.byName['Transporte']!.id: const Money(400000),
      harness.byName['Hogar']!.id: null,
      harness.byName['Salud']!.id: const Money(85000),
    });
    expect(await tester.runAsync(harness.limits), {
      'Alimentación': 650000,
      'Transporte': 400000,
      'Ocio y salidas': 350000,
      'Educación': 400000,
      'Salud': 85000,
    });
    expect(harness.done, 1);
  });

  testWidgets('a failed save stays, keeps the text and says so', (
    tester,
  ) async {
    final harness = await _pump(tester);
    harness.budgets.failWith = Exception('disk');
    await _type(tester, 'Transporte', '400000');

    await tester.tap(find.byType(MonniPrimaryButton));
    await _settle(tester);

    expect(
      find.text('No se pudieron guardar los topes. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(harness.done, 0);
    expect(
      tester.widget<TextField>(_field('Transporte')).controller!.text,
      '400.000',
    );
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('a category archived meanwhile: a message and the list '
      'reloads', (tester) async {
    final harness = await _pump(tester);
    harness.budgets.failWith = BudgetCategoryArchived(
      harness.byName['Salud']!.id,
    );
    await _type(tester, 'Salud', '1000');

    await tester.runAsync(
      () => harness.categories.archive(harness.byName['Salud']!.id),
    );
    await tester.tap(find.byType(MonniPrimaryButton));
    await _settle(tester);

    expect(find.text('Una categoría ya no está disponible.'), findsOneWidget);
    expect(find.widgetWithText(MonniLimitRow, 'Salud'), findsNothing);
  });

  testWidgets('cancel without changes leaves at once', (tester) async {
    final harness = await _pump(tester);

    await tester.tap(find.text('Cancelar'));
    await _settle(tester);

    expect(find.byType(MonniConfirmSheet), findsNothing);
    expect(harness.done, 1);
  });

  testWidgets('cancel with changes asks; «Seguir editando» stays, '
      '«Descartar» leaves without saving', (tester) async {
    final harness = await _pump(tester);
    await _type(tester, 'Transporte', '400000');

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    await tester.tap(find.text('Seguir editando'));
    await tester.pumpAndSettle();
    expect(harness.done, 0);
    expect(
      tester.widget<TextField>(_field('Transporte')).controller!.text,
      '400.000',
    );

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await _settle(tester);

    expect(harness.done, 1);
    expect(harness.budgets.saved, isEmpty);
    expect((await tester.runAsync(harness.limits))!['Transporte'], 300000);
  });

  testWidgets('the system back with changes asks too', (tester) async {
    final harness = await _pump(tester);
    await _type(tester, 'Transporte', '400000');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('¿Descartar los cambios?'), findsOneWidget);
    expect(harness.done, 0);
  });

  testWidgets('saving with every field empty asks, then clears the month', (
    tester,
  ) async {
    final harness = await _pump(tester);
    for (final name in [
      'Alimentación',
      'Transporte',
      'Ocio y salidas',
      'Hogar',
      'Educación',
    ]) {
      await _type(tester, name, '');
    }

    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar todos los topes de noviembre?'), findsOneWidget);
    expect(
      find.text('El mes queda sin presupuesto y no se volverá a copiar.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Quitar topes'));
    await _settleSave(tester);

    expect(await tester.runAsync(harness.limits), isEmpty);
    expect(harness.done, 1);
  });

  testWidgets('creating a budget from nothing', (tester) async {
    final harness = await _pump(tester, figmaLimits: false);
    expect(find.text('Sin tope'), findsNWidgets(6));
    expect(_total(tester), _money.format(Money.zero));

    await _type(tester, 'Alimentación', '650000');
    await tester.tap(find.byType(MonniPrimaryButton));
    await _settleSave(tester);

    expect(await tester.runAsync(harness.limits), {'Alimentación': 650000});
  });

  testWidgets('with the keyboard open the save button stays above it', (
    tester,
  ) async {
    await _pump(tester, size: const Size(390, 844));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);

    await tester.tap(_field('Salud'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final button = tester.getRect(find.byType(MonniPrimaryButton));
    expect(button.bottom, lessThanOrEqualTo(844 - 300));
    final field = tester.getRect(_field('Salud'));
    expect(field.bottom, lessThanOrEqualTo(button.top));
  });

  testWidgets('a long amount fits and the total is never cut', (tester) async {
    await _pump(tester);

    await _type(tester, 'Alimentación', '999999999999');

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<TextField>(_field('Alimentación')).controller!.text,
      '999.999.999.999',
    );
  });

  testWidgets('a 200% font on a 320 px phone does not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, size: const Size(320, 2400));
    await _type(tester, 'Transporte', '0');

    expect(tester.takeException(), isNull);
  });
}
