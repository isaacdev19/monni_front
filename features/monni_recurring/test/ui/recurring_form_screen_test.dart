import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _today = LocalDate(2026, 11, 15);
final _nov = YearMonth(2026, 11);
const _colors = MonniColors.light;

/// The Drift repository, which can fail its next write.
final class _Recurring implements RecurringRepository {
  _Recurring(this._inner);

  final RecurringRepository _inner;
  Object? failNext;

  Future<T> _write<T>(Future<T> Function() write) {
    final failure = failNext;
    if (failure == null) return write();
    failNext = null;
    return Future.error(failure);
  }

  @override
  Stream<List<RecurringItem>> watchAll() => _inner.watchAll();

  @override
  Stream<List<RecurringItem>> watchActive() => _inner.watchActive();

  @override
  Stream<List<RecurringItem>> watchForMonth(YearMonth month) =>
      _inner.watchForMonth(month);

  @override
  Future<RecurringItem?> findById(String id) => _inner.findById(id);

  @override
  Future<RecurringItem> create(RecurringItemInput input) =>
      _write(() => _inner.create(input));

  @override
  Future<RecurringItem> update(String id, RecurringItemInput input) =>
      _write(() => _inner.update(id, input));

  @override
  Future<void> pause(String id) => _write(() => _inner.pause(id));

  @override
  Future<void> resume(String id) => _write(() => _inner.resume(id));

  @override
  Future<void> delete(String id) => _write(() => _inner.delete(id));
}

final class _Harness {
  late DriftCategoryRepository categories;
  late _Recurring recurring;
  late DriftTransactionRepository transactions;
  late RecurringPayments payments;
  late Category home;
  late Category market;
  late Category old;
  int done = 0;

  /// Runs [body] outside the fake clock, where Drift works.
  Future<T> run<T>(WidgetTester tester, Future<T> Function() body) async =>
      (await tester.runAsync(body)) as T;

  Future<RecurringItem> add(
    WidgetTester tester, {
    String name = 'Arriendo',
    int pesos = 1250000,
    Category? category,
  }) => run(
    tester,
    () => recurring.create(
      RecurringItemInput(
        name: name,
        amount: Money(pesos),
        categoryId: (category ?? home).id,
        dayOfMonth: 5,
        startMonth: YearMonth(2026, 1),
      ),
    ),
  );

  Future<List<RecurringItem>> all(WidgetTester tester) =>
      run(tester, () => recurring.watchAll().first);

  Future<RecurringItem?> find(WidgetTester tester, String id) =>
      run(tester, () => recurring.findById(id));
}

Future<_Harness> _harness(WidgetTester tester) async {
  final h = _Harness();
  await tester.runAsync(() async {
    final db = openTestDatabase();
    final clock = steppingClock();
    h.categories = DriftCategoryRepository(db, now: clock);
    h.transactions = DriftTransactionRepository(
      db,
      categories: h.categories,
      now: clock,
    );
    h
      ..recurring = _Recurring(
        DriftRecurringRepository(db, categories: h.categories, now: clock),
      )
      ..payments = TransactionRecurringPayments(h.transactions);
    h.home = await h.categories.create(
      name: 'Hogar',
      kind: EntryKind.expense,
      icon: CategoryIcon.house,
    );
    h.market = await h.categories.create(
      name: 'Mercado',
      kind: EntryKind.expense,
      icon: CategoryIcon.cart,
    );
    h.old = await h.categories.create(
      name: 'Viejo',
      kind: EntryKind.expense,
      icon: CategoryIcon.heart,
    );
  });
  return h;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

final _navigator = GlobalKey<NavigatorState>();

/// A home screen with the form pushed over it, so «Cancelar» and back
/// have somewhere to go.
Future<void> _open(
  WidgetTester tester,
  _Harness h, {
  String? itemId,
  Size size = const Size(390, 900),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: _navigator,
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: Text('Inicio')),
    ),
  );
  unawaited(
    _navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => RecurringFormScreen(
          recurring: h.recurring,
          categories: h.categories,
          itemId: itemId,
          today: () => _today,
          onDone: () {
            h.done++;
            Navigator.of(context).pop();
          },
        ),
      ),
    ),
  );
  await _settle(tester);
}

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(MonniFormInputRow, label),
  matching: find.byType(TextField),
);

Finder _row(String label) => find.widgetWithText(MonniFormRow, label);

bool _canSave(WidgetTester tester) =>
    tester
        .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
        .onPressed !=
    null;

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.enterText(_field(label), text);
  await tester.pump();
}

Future<void> _pickCategory(WidgetTester tester, String name) async {
  await tester.tap(_row('Categoría'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(MonniCategoryOption),
      matching: find.text(name),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens «Desde» or «Hasta», moves to [year] and picks [month] there.
Future<void> _pickMonth(
  WidgetTester tester,
  String row,
  int year,
  String month,
) async {
  await tester.tap(_row(row));
  await tester.pumpAndSettle();
  while (int.parse(_shownYear(tester)) < year) {
    await tester.tap(find.bySemanticsLabel('Año siguiente'));
    await tester.pumpAndSettle();
  }
  while (int.parse(_shownYear(tester)) > year) {
    await tester.tap(find.bySemanticsLabel('Año anterior'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.widgetWithText(MonniFilterChip, month));
  await tester.pumpAndSettle();
}

String _shownYear(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? '')
    .firstWhere((t) => RegExp(r'^\d{4}$').hasMatch(t));

Future<void> _fillValid(WidgetTester tester) async {
  await _type(tester, 'Nombre', 'Arriendo');
  await _type(tester, 'Monto', '1250000');
  await _pickCategory(tester, 'Hogar');
  await _type(tester, 'Día del mes', '5');
}

Color? _labelColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style!.color;

void main() {
  group('Nuevo gasto fijo', () {
    testWidgets('opens empty (51:1356): placeholders, «Desde» this month, '
        'no end, no errors and the button off', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      expect(find.text('Nuevo gasto fijo'), findsOneWidget);
      expect(find.text('Gastos fijos'), findsOneWidget);
      expect(find.text('Ej. Arriendo'), findsOneWidget);
      expect(find.text('Elige una categoría'), findsOneWidget);
      expect(find.text('1 a 31'), findsOneWidget);
      expect(find.text('Noviembre 2026'), findsOneWidget);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
      expect(
        find.text(
          'Si el mes tiene menos días, el pago vence el último día del mes.',
        ),
        findsOneWidget,
      );
      expect(find.text('Activo'), findsNothing);
      expect(find.text('Eliminar gasto fijo'), findsNothing);
      expect(find.text('Guardar gasto fijo'), findsOneWidget);
      expect(_canSave(tester), isFalse);
      expect(_labelColor(tester, 'Nombre'), _colors.text.secondary);
    });

    testWidgets('valid fields: saves the item and leaves', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await _fillValid(tester);
      expect(find.text('1.250.000'), findsOneWidget);
      expect(_row('Categoría'), findsOneWidget);
      expect(
        find.descendant(of: _row('Categoría'), matching: find.text('Hogar')),
        findsOneWidget,
      );
      expect(_canSave(tester), isTrue);

      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);

      final item = (await h.all(tester)).single;
      expect(item.name, 'Arriendo');
      expect(item.amount, const Money(1250000));
      expect(item.categoryId, h.home.id);
      expect(item.dayOfMonth, 5);
      expect(item.startMonth, _nov);
      expect(item.endMonth, isNull);
      expect(item.isActive, isTrue);
      expect(h.done, 1);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('the button stays off without a category', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await _type(tester, 'Nombre', 'Arriendo');
      await _type(tester, 'Monto', '1250000');
      await _type(tester, 'Día del mes', '5');

      expect(_canSave(tester), isFalse);
      await _pickCategory(tester, 'Mercado');
      expect(_canSave(tester), isTrue);
    });

    testWidgets('errors (51:1587): each on its row, in coral, and the '
        'button off', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _fillValid(tester);

      // A name emptied after typing.
      await _type(tester, 'Nombre', '');
      expect(find.text('Escribe un nombre'), findsOneWidget);
      expect(_labelColor(tester, 'Nombre'), _colors.status.dangerText);
      expect(_canSave(tester), isFalse);

      await _type(tester, 'Monto', '0');
      expect(find.text('Escribe un monto mayor a 0'), findsOneWidget);

      for (final day in ['0', '32']) {
        await _type(tester, 'Día del mes', day);
        expect(find.text('Escribe un día entre 1 y 31'), findsOneWidget);
      }
      expect(
        tester
            .widget<Text>(find.text('Escribe un día entre 1 y 31'))
            .style!
            .color,
        _colors.status.dangerText,
      );

      await _type(tester, 'Nombre', 'Arriendo');
      await _type(tester, 'Monto', '5');
      await _type(tester, 'Día del mes', '31');
      expect(find.text('Escribe un nombre'), findsNothing);
      expect(find.text('Escribe un monto mayor a 0'), findsNothing);
      expect(find.text('Escribe un día entre 1 y 31'), findsNothing);
      expect(_canSave(tester), isTrue);
    });

    testWidgets('a field left empty shows its error; one never visited '
        'does not', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await tester.tap(_field('Nombre'));
      await tester.pump();
      await tester.tap(_field('Día del mes'));
      await tester.pump();

      expect(find.text('Escribe un nombre'), findsOneWidget);
      expect(find.text('Escribe un monto mayor a 0'), findsNothing);
      expect(find.text('Escribe un día entre 1 y 31'), findsNothing);
    });

    testWidgets('the day takes only two digits; letters are dropped', (
      tester,
    ) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await _type(tester, 'Día del mes', '1a5');
      expect(find.text('15'), findsOneWidget);
      await _type(tester, 'Día del mes', '123');
      expect(
        tester.widget<TextField>(_field('Día del mes')).controller!.text,
        hasLength(lessThanOrEqualTo(2)),
      );
    });

    testWidgets('the name stops at 40 characters', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await _type(tester, 'Nombre', 'a' * 45);

      expect(
        tester.widget<TextField>(_field('Nombre')).controller!.text,
        'a' * 40,
      );
      expect(find.text('Escribe un nombre'), findsNothing);
    });

    testWidgets('the selector offers only active expense categories', (
      tester,
    ) async {
      final h = await _harness(tester);
      await tester.runAsync(() => h.categories.archive(h.old.id));
      await _open(tester, h);

      await tester.tap(_row('Categoría'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widgetList<MonniCategoryOption>(find.byType(MonniCategoryOption))
            .map((o) => o.label),
        ['Hogar', 'Mercado'],
      );
    });

    testWidgets('«Hasta» before «Desde»: the error on «Hasta», the button '
        'off; «Sin fecha de fin» clears it', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _fillValid(tester);

      await _pickMonth(tester, 'Hasta', 2027, 'Marzo');
      expect(find.text('Marzo 2027'), findsOneWidget);
      expect(_canSave(tester), isTrue);

      await _pickMonth(tester, 'Desde', 2027, 'Abril');
      expect(find.text('Abril 2027'), findsOneWidget);
      expect(
        find.text('Elige un mes igual o posterior a Desde'),
        findsOneWidget,
      );
      expect(_labelColor(tester, 'Hasta'), _colors.status.dangerText);
      expect(_canSave(tester), isFalse);

      await tester.tap(_row('Hasta'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(MonniFilterChip, 'Sin fecha de fin'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Elige un mes igual o posterior a Desde'), findsNothing);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
      expect(_canSave(tester), isTrue);

      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);
      final item = (await h.all(tester)).single;
      expect(item.startMonth, YearMonth(2027, 4));
      expect(item.endMonth, isNull);
    });

    testWidgets('a month picked in «Hasta» is saved', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _fillValid(tester);

      await _pickMonth(tester, 'Hasta', 2027, 'Junio');
      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);

      expect((await h.all(tester)).single.endMonth, YearMonth(2027, 6));
    });

    testWidgets('a category archived meanwhile: the message, and it must '
        'be picked again', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _fillValid(tester);
      h.recurring.failNext = RecurringCategoryArchived(h.home.id);

      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);

      expect(
        find.text('Esa categoría ya no está disponible. Elige otra.'),
        findsOneWidget,
      );
      expect(find.text('Elige una categoría'), findsOneWidget);
      expect(_canSave(tester), isFalse);
      expect(h.done, 0);
    });

    testWidgets('a save that fails: the message, and it can be retried', (
      tester,
    ) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _fillValid(tester);
      h.recurring.failNext = StateError('disk full');

      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);

      expect(
        find.text('No se pudo guardar el gasto fijo. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(h.done, 0);
      expect(_canSave(tester), isTrue);

      // The message goes away by itself.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar gasto fijo'));
      await _settle(tester);
      expect(await h.all(tester), hasLength(1));
      expect(h.done, 1);
    });
  });

  group('the month sheet', () {
    testWidgets('«Hasta» disables the months before «Desde»; the years go '
        'from one back to five ahead', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await tester.tap(_row('Hasta'));
      await tester.pumpAndSettle();
      expect(_shownYear(tester), '2026');
      expect(find.text('Hasta'), findsWidgets);

      // October 2026 comes before «Desde» (November 2026).
      await tester.tap(
        find.widgetWithText(MonniFilterChip, 'Octubre'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byType(MonniFilterChip), findsWidgets);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Octubre')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );

      await tester.tap(find.bySemanticsLabel('Año anterior'));
      await tester.pumpAndSettle();
      expect(_shownYear(tester), '2025');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Año anterior')),
        isSemantics(isEnabled: false, hasEnabledState: true, isButton: true),
      );
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.bySemanticsLabel('Año siguiente'));
        await tester.pumpAndSettle();
      }
      expect(_shownYear(tester), '2031');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Año siguiente')),
        isSemantics(isEnabled: false, hasEnabledState: true, isButton: true),
      );
    });

    testWidgets('closing the sheet changes nothing', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await tester.tap(_row('Desde'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Noviembre 2026'), findsOneWidget);
    });
  });

  group('Editar gasto fijo', () {
    testWidgets('opens with the saved values (51:1466)', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);

      expect(find.text('Editar gasto fijo'), findsOneWidget);
      expect(find.text('Arriendo'), findsOneWidget);
      expect(find.text('1.250.000'), findsOneWidget);
      expect(find.text('Hogar'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Enero 2026'), findsOneWidget);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.text('Se muestra cada mes'), findsOneWidget);
      expect(
        tester.widget<MonniSwitch>(find.byType(MonniSwitch)).value,
        isTrue,
      );
      expect(find.text('Eliminar gasto fijo'), findsOneWidget);
      expect(find.text('Guardar cambios'), findsOneWidget);
      expect(_canSave(tester), isTrue);
    });

    testWidgets('a new amount is saved; the payment of this month keeps '
        'what was paid', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await h.run(
        tester,
        () => MarkRecurringPaid(h.payments)(
          item: rent,
          month: _nov,
          today: _today,
        ),
      );
      await _open(tester, h, itemId: rent.id);

      await _type(tester, 'Monto', '1300000');
      await tester.tap(find.text('Guardar cambios'));
      await _settle(tester);

      expect((await h.find(tester, rent.id))!.amount, const Money(1300000));
      final paid = await h.run(tester, () => h.payments.watchMonth(_nov).first);
      expect(paid[rent.id]!.amount, const Money(1250000));
      expect(h.done, 1);
    });

    testWidgets('«Activo» off pauses it on save; on resumes it', (
      tester,
    ) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);

      await tester.tap(find.byType(MonniSwitch));
      await tester.pump();
      expect(find.text('En pausa'), findsOneWidget);
      // Nothing changes until «Guardar cambios».
      expect((await h.find(tester, rent.id))!.isActive, isTrue);
      await tester.tap(find.text('Guardar cambios'));
      await _settle(tester);
      expect((await h.find(tester, rent.id))!.isActive, isFalse);

      await _open(tester, h, itemId: rent.id);
      expect(find.text('En pausa'), findsOneWidget);
      await tester.tap(find.byType(MonniSwitch));
      await tester.pump();
      await tester.tap(find.text('Guardar cambios'));
      await _settle(tester);
      expect((await h.find(tester, rent.id))!.isActive, isTrue);
    });

    testWidgets('an archived category: shown, offered marked, and kept on '
        'save', (tester) async {
      final h = await _harness(tester);
      final gym = await h.add(tester, name: 'Gimnasio', category: h.old);
      await tester.runAsync(() => h.categories.archive(h.old.id));
      await _open(tester, h, itemId: gym.id);

      expect(find.text('Viejo'), findsOneWidget);
      await tester.tap(_row('Categoría'));
      await tester.pumpAndSettle();
      final options = tester
          .widgetList<MonniCategoryOption>(find.byType(MonniCategoryOption))
          .toList();
      expect(options.map((o) => o.label), ['Hogar', 'Mercado', 'Viejo']);
      expect(options.map((o) => o.selected), [false, false, true]);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await _type(tester, 'Monto', '95000');
      await tester.tap(find.text('Guardar cambios'));
      await _settle(tester);

      final saved = await h.find(tester, gym.id);
      expect(saved!.categoryId, h.old.id);
      expect(saved.amount, const Money(95000));
      expect(h.done, 1);
    });

    testWidgets('an item that no longer exists: the message, no form', (
      tester,
    ) async {
      final h = await _harness(tester);
      await _open(tester, h, itemId: 'missing');

      expect(find.text('Este gasto fijo ya no existe.'), findsOneWidget);
      expect(find.byType(MonniFormCard), findsNothing);
      expect(find.byType(MonniPrimaryButton), findsNothing);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(h.done, 1);
    });
  });

  group('Cancelar', () {
    testWidgets('without changes: leaves at once', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('¿Descartar los cambios?'), findsNothing);
      expect(h.done, 1);
    });

    testWidgets('with changes: asks; «Seguir editando» stays, «Descartar» '
        'leaves without saving', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);
      await _type(tester, 'Nombre', 'Arriendo apto');

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar los cambios?'), findsOneWidget);
      await tester.tap(find.text('Seguir editando'));
      await tester.pumpAndSettle();
      expect(h.done, 0);
      expect(find.text('Arriendo apto'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();

      expect(h.done, 1);
      expect((await h.find(tester, rent.id))!.name, 'Arriendo');
    });

    testWidgets('the system back asks the same with changes', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _type(tester, 'Nombre', 'Luz');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar los cambios?'), findsOneWidget);
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();

      expect(h.done, 1);
      expect(await h.all(tester), isEmpty);
    });

    testWidgets('the system back without changes leaves', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Inicio'), findsOneWidget);
      expect(find.text('¿Descartar los cambios?'), findsNothing);
    });
  });

  group('Eliminar', () {
    testWidgets('asks first (51:1700); «Cancelar» keeps it', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);

      await tester.tap(find.text('Eliminar gasto fijo'));
      await tester.pumpAndSettle();

      expect(find.text('¿Eliminar este gasto fijo?'), findsOneWidget);
      expect(
        find.text(
          'Dejará de aparecer cada mes. Los pagos que ya registraste se '
          'conservan en Movimientos.',
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(MonniConfirmDialog),
          matching: find.text('Cancelar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(await h.find(tester, rent.id), isNotNull);
      expect(h.done, 0);
    });

    testWidgets('«Eliminar» soft deletes it; the payments stay untouched in '
        'Movimientos and in Pagados', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await h.run(
        tester,
        () => MarkRecurringPaid(h.payments)(
          item: rent,
          month: _nov,
          today: _today,
        ),
      );
      final before = await h.run(
        tester,
        () => h.transactions.watchMonth(_nov).first,
      );
      await _open(tester, h, itemId: rent.id);

      await tester.tap(find.text('Eliminar gasto fijo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await _settle(tester);

      expect(await h.find(tester, rent.id), isNull);
      expect(h.done, 1);
      final after = await h.run(
        tester,
        () => h.transactions.watchMonth(_nov).first,
      );
      expect(after, hasLength(1));
      final payment = after.single;
      expect(payment.id, before.single.id);
      expect(payment.amount, const Money(1250000));
      expect(payment.recurringItemId, rent.id);
      expect(payment.date, before.single.date);
      expect(payment.deletedAt, isNull);
      expect(payment.updatedAt, before.single.updatedAt);
      final month = await h.run(
        tester,
        () => WatchRecurringMonth(items: h.recurring, payments: h.payments)(
          _nov,
          _today,
        ).first,
      );
      expect(month.paid.single.name, 'Arriendo');
      expect(month.paid.single.item, isNull);
    });

    testWidgets('a delete that fails: the message, and it stays', (
      tester,
    ) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id);
      h.recurring.failNext = StateError('disk full');

      await tester.tap(find.text('Eliminar gasto fijo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await _settle(tester);

      expect(
        find.text('No se pudo eliminar el gasto fijo. Intenta de nuevo.'),
        findsOneWidget,
      );
      expect(await h.find(tester, rent.id), isNotNull);
      expect(h.done, 0);
    });
  });

  group('layout and screen readers', () {
    testWidgets('with the keyboard open, the focused field and the button '
        'are in view', (tester) async {
      final h = await _harness(tester);
      final rent = await h.add(tester);
      await _open(tester, h, itemId: rent.id, size: const Size(390, 700));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(_field('Día del mes'));
      await tester.pumpAndSettle();

      const visibleBottom = 700 - 300;
      final field = tester.getRect(_field('Día del mes'));
      final button = tester.getRect(find.byType(MonniPrimaryButton));
      expect(field.top, greaterThanOrEqualTo(0));
      expect(field.bottom, lessThanOrEqualTo(button.top));
      expect(button.bottom, lessThanOrEqualTo(visibleBottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('200 % text on a 320 px phone, a 40-character name, a huge '
        'amount and errors: no overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _harness(tester);
      final long = await h.add(
        tester,
        name: 'Medicina prepagada familiar con odontolo',
        pesos: 999999999999,
      );
      await _open(tester, h, itemId: long.id, size: const Size(320, 640));

      await _type(tester, 'Día del mes', '32');
      await _type(tester, 'Nombre', '');
      expect(tester.takeException(), isNull);

      await tester.tap(_row('Hasta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('every field has its label; errors are live regions; the '
        'keyboard moves Nombre → Monto → Día', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await _harness(tester);
      await _open(tester, h);

      for (final label in ['Nombre', 'Monto', 'Día del mes']) {
        final node = tester.getSemantics(_field(label));
        // The label, then the placeholder.
        expect(node.label, startsWith(label), reason: label);
        expect(node, isSemantics(isTextField: true), reason: label);
      }
      expect(
        find.bySemanticsLabel(
          RegExp('^Categoría.*Elige una categoría', dotAll: true),
        ),
        findsOneWidget,
      );

      await tester.tap(_field('Nombre'));
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(
        tester.widget<TextField>(_field('Monto')).focusNode!.hasFocus,
        isTrue,
      );
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(
        tester.widget<TextField>(_field('Día del mes')).focusNode!.hasFocus,
        isTrue,
      );

      await _type(tester, 'Día del mes', '32');
      expect(
        tester.getSemantics(find.text('Escribe un día entre 1 y 31')),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(find.byType(MonniPrimaryButton)),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });
  });
}
