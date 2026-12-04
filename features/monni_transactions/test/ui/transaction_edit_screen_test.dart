import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

final _l10n = lookupAppLocalizations(const Locale('es'));
final _today = LocalDate(2026, 11, 4);
final _nov = YearMonth(2026, 11);

/// The database, the repositories and what the screen reported.
final class _Harness {
  _Harness(this.db, this.categories, this.transactions);

  final MonniDatabase db;
  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  int done = 0;
  final List<(String, YearMonth)> undone = [];

  /// Drift streams and writes need real timers: run them outside the fake
  /// clock.
  Future<T> run<T>(WidgetTester tester, Future<T> Function() body) async =>
      (await tester.runAsync(body)) as T;

  Future<Category> expenseCategory(WidgetTester tester, String name) async =>
      (await run(
        tester,
        () => categories.watchCategories(EntryKind.expense).first,
      )).firstWhere((c) => c.name == name);

  Future<Transaction> saved(WidgetTester tester, String id) async =>
      (await run<Transaction?>(tester, () => transactions.findById(id)))!;

  Future<MonthSummary> summary(WidgetTester tester) =>
      run(tester, () => transactions.watchMonthSummary(_nov).first);

  Future<String> insertRecurringItem(WidgetTester tester, String categoryId) =>
      run(tester, () async {
        final row = await db
            .into(db.recurringItems)
            .insertReturning(
              RecurringItemsCompanion.insert(
                name: 'Arriendo',
                kind: EntryKind.expense,
                amount: 1250000,
                categoryId: categoryId,
                dayOfMonth: 5,
                startMonth: '2026-01',
              ),
            );
        return row.id;
      });
}

/// Fails every delete and restore; reads come from [inner].
final class _FailingWrites implements TransactionRepository {
  _FailingWrites(this.inner);

  final TransactionRepository inner;

  @override
  Future<Transaction?> findById(String id) => inner.findById(id);

  @override
  Future<void> delete(String id) async => throw Exception('disk full');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_Harness> _open() async {
  final db = MonniDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  final categories = DriftCategoryRepository(db);
  await DefaultCategoriesSeeder(db).seedIfEmpty(_l10n);
  return _Harness(
    db,
    categories,
    DriftTransactionRepository(db, categories: categories),
  );
}

Future<_Harness> _setUp(
  WidgetTester tester, {
  Size size = const Size(390, 1100),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final harness = (await tester.runAsync(_open))!;
  addTearDown(harness.db.close);
  return harness;
}

/// Opens the screen over a «Movimientos» page, like the app: onDone
/// closes it, and snackbars show on that page.
Future<void> _pumpScreen(
  WidgetTester tester,
  _Harness harness, {
  String? id,
  TransactionRepository? transactions,
  bool withUndo = true,
}) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: Center(child: Text('Movimientos'))),
    ),
  );
  unawaited(
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => TransactionFormScreen(
          transactionId: id,
          transactions: transactions ?? harness.transactions,
          categories: harness.categories,
          onDone: () {
            harness.done++;
            Navigator.of(context).pop();
          },
          undoPayment: withUndo
              ? ({required itemId, required month}) {
                  harness.undone.add((itemId, month));
                  return harness.transactions.undoRecurringPayment(
                    itemId,
                    month,
                  );
                }
              : null,
          today: () => _today,
        ),
      ),
    ),
  );
  await tester.pump();
  // The screen loads the transaction with real I/O.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

/// Whether the screen was closed and «Movimientos» shows again.
bool _closed(WidgetTester tester) =>
    find.byType(TransactionFormScreen).evaluate().isEmpty &&
    find.text('Movimientos').evaluate().isNotEmpty;

/// A saved expense of 185.400 in Mercado on 2 Nov with the note «Cena».
Future<Transaction> _seedExpense(
  WidgetTester tester,
  _Harness harness, {
  String category = 'Mercado',
}) async {
  final market = await harness.expenseCategory(tester, category);
  return harness.run(
    tester,
    () => harness.transactions.create(
      TransactionInput(
        kind: EntryKind.expense,
        amount: const Money(185400),
        categoryId: market.id,
        date: LocalDate(2026, 11, 2),
        note: 'Cena',
      ),
    ),
  );
}

/// The November payment of a fixed expense, of 1.250.000 in Hogar.
Future<Transaction> _seedPayment(WidgetTester tester, _Harness harness) async {
  final home = await harness.expenseCategory(tester, 'Hogar');
  final itemId = await harness.insertRecurringItem(tester, home.id);
  return harness.run(
    tester,
    () => harness.transactions.payRecurring(
      TransactionInput(
        kind: EntryKind.expense,
        amount: const Money(1250000),
        categoryId: home.id,
        date: LocalDate(2026, 11, 3),
        note: 'Arriendo',
        isFixed: true,
        recurringItemId: itemId,
      ),
    ),
  );
}

Finder get _amountField => find.descendant(
  of: find.byType(MonniAmountInput),
  matching: find.byType(TextField),
);

String _amountText(WidgetTester tester) =>
    tester.widget<TextField>(_amountField).controller!.text;

Finder _option(String name) => find.widgetWithText(MonniCategoryOption, name);

bool _isSelected(WidgetTester tester, String name) =>
    tester.widget<MonniCategoryOption>(_option(name)).selected;

bool _saveEnabled(WidgetTester tester) =>
    tester
        .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
        .onPressed !=
    null;

/// Taps [finder] and lets the screen's real I/O finish.
Future<void> _tapAndWait(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens the saved expense filled in, with the edit texts', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);

    await _pumpScreen(tester, harness, id: saved.id);

    expect(find.text('Editar movimiento'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(_amountText(tester), '185.400');
    expect(_isSelected(tester, 'Mercado'), isTrue);
    expect(find.text('2 de noviembre'), findsOneWidget);
    expect(find.text('Cena'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);
    expect(find.text('Eliminar movimiento'), findsOneWidget);
    expect(find.text('Deshacer pago'), findsNothing);
    expect(find.byType(MonniNotice), findsNothing);
    expect(find.text('Escribe un monto mayor a 0'), findsNothing);
    // The fixed switch stays for a plain expense.
    expect(find.text('Tipo de gasto'), findsOneWidget);
  });

  testWidgets('the kind cannot change while editing', (tester) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    await _pumpScreen(tester, harness, id: saved.id);

    final control = tester.widget<MonniSegmentedControl>(
      find.byType(MonniSegmentedControl),
    );
    expect(control.onChanged, isNull);
    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<MonniSegmentedControl>(find.byType(MonniSegmentedControl))
          .selectedIndex,
      0,
    );
    expect(_isSelected(tester, 'Mercado'), isTrue);
  });

  testWidgets('saving updates the transaction and calls onDone once', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    final food = await harness.expenseCategory(tester, 'Comida');
    await _pumpScreen(tester, harness, id: saved.id);

    await tester.enterText(_amountField, '200000');
    await tester.tap(_option('Comida'));
    await tester.enterText(
      find.descendant(
        of: find.byType(MonniNoteField),
        matching: find.byType(TextField),
      ),
      'Almuerzo',
    );
    await tester.pump();
    await _tapAndWait(tester, find.text('Guardar cambios'));

    final updated = await harness.saved(tester, saved.id);
    expect(updated.amount, const Money(200000));
    expect(updated.categoryId, food.id);
    expect(updated.note, 'Almuerzo');
    expect(updated.date, LocalDate(2026, 11, 2));
    expect(updated.kind, EntryKind.expense);
    expect(updated.createdAt, saved.createdAt);
    expect(harness.done, 1);
    expect((await harness.summary(tester)).expenses, const Money(200000));
  });

  testWidgets('an archived category stays selected and is kept on save', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness, category: 'Salud');
    await harness.run(
      tester,
      () => harness.categories.archive(saved.categoryId),
    );
    await _pumpScreen(tester, harness, id: saved.id);

    expect(_option('Salud'), findsOneWidget);
    expect(_isSelected(tester, 'Salud'), isTrue);
    expect(_saveEnabled(tester), isTrue);

    await tester.enterText(_amountField, '90000');
    await tester.pump();
    await _tapAndWait(tester, find.text('Guardar cambios'));

    final updated = await harness.saved(tester, saved.id);
    expect(updated.categoryId, saved.categoryId);
    expect(updated.amount, const Money(90000));
    expect(harness.done, 1);
  });

  testWidgets('an amount left at 0 or empty shows the error and saves off', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    await _pumpScreen(tester, harness, id: saved.id);

    await tester.enterText(_amountField, '0');
    await tester.pump();

    expect(_amountText(tester), '0');
    expect(find.text('Escribe un monto mayor a 0'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await tester.enterText(_amountField, '');
    await tester.pump();
    expect(find.text('Escribe un monto mayor a 0'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await tester.enterText(_amountField, '5');
    await tester.pump();
    expect(find.text('Escribe un monto mayor a 0'), findsNothing);
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('Registrar shows the amount error only after typing', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    await _pumpScreen(tester, harness);

    expect(find.text('Escribe un monto mayor a 0'), findsNothing);
    expect(find.text('Eliminar movimiento'), findsNothing);
    expect(find.text('Guardar movimiento'), findsOneWidget);

    await tester.enterText(_amountField, '0');
    await tester.pump();
    expect(find.text('Escribe un monto mayor a 0'), findsOneWidget);
  });

  group('delete', () {
    testWidgets('asks first; Cancelar keeps it', (tester) async {
      final harness = await _setUp(tester);
      final saved = await _seedExpense(tester, harness);
      await _pumpScreen(tester, harness, id: saved.id);

      await _tapAndWait(tester, find.text('Eliminar movimiento'));

      expect(find.text('¿Eliminar este movimiento?'), findsOneWidget);
      expect(
        find.text(
          'Dejará de contar en tu disponible y en el presupuesto. '
          'Podrás deshacerlo unos segundos después.',
        ),
        findsOneWidget,
      );
      await _tapAndWait(tester, find.text('Cancelar'));

      expect((await harness.saved(tester, saved.id)).isDeleted, isFalse);
      expect(harness.done, 0);
    });

    testWidgets('Eliminar soft deletes, goes back and offers Deshacer', (
      tester,
    ) async {
      final harness = await _setUp(tester);
      final saved = await _seedExpense(tester, harness);
      await _pumpScreen(tester, harness, id: saved.id);

      await _tapAndWait(tester, find.text('Eliminar movimiento'));
      await _tapAndWait(tester, find.text('Eliminar'));

      final deleted = await harness.saved(tester, saved.id);
      expect(deleted.isDeleted, isTrue);
      expect(harness.done, 1);
      expect(_closed(tester), isTrue);
      expect((await harness.summary(tester)).expenses, Money.zero);
      expect(find.text('Movimiento eliminado'), findsOneWidget);

      await _tapAndWait(tester, find.text('Deshacer'));

      expect((await harness.saved(tester, saved.id)).isDeleted, isFalse);
      expect((await harness.summary(tester)).expenses, const Money(185400));
      expect(find.text('Movimiento eliminado'), findsNothing);
    });

    testWidgets('a failed delete says so and stays', (tester) async {
      final harness = await _setUp(tester);
      final saved = await _seedExpense(tester, harness);
      await _pumpScreen(
        tester,
        harness,
        id: saved.id,
        transactions: _FailingWrites(harness.transactions),
      );

      await _tapAndWait(tester, find.text('Eliminar movimiento'));
      await _tapAndWait(tester, find.text('Eliminar'));

      expect(
        find.text('No se pudo eliminar. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(harness.done, 0);
      expect(find.text('Eliminar movimiento'), findsOneWidget);
    });
  });

  group('recurring payment', () {
    testWidgets('shows the notice and Deshacer pago instead of deleting', (
      tester,
    ) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id);

      expect(find.text('Este pago viene de un gasto fijo'), findsOneWidget);
      expect(
        find.text('Si lo deshaces, el gasto fijo vuelve a Pendientes.'),
        findsOneWidget,
      );
      expect(find.text('Deshacer pago'), findsOneWidget);
      expect(find.text('Eliminar movimiento'), findsNothing);
      // Always fixed: no switch.
      expect(find.text('Tipo de gasto'), findsNothing);
      expect(_amountText(tester), '1.250.000');
    });

    testWidgets('Deshacer pago undoes it with the use case; Deshacer brings '
        'it back', (tester) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id);

      await _tapAndWait(tester, find.text('Deshacer pago'));

      expect(harness.undone, [(paid.recurringItemId!, _nov)]);
      expect((await harness.saved(tester, paid.id)).isDeleted, isTrue);
      expect(harness.done, 1);
      expect(find.text('Pago deshecho'), findsOneWidget);

      await _tapAndWait(tester, find.text('Deshacer'));

      final back = await harness.saved(tester, paid.id);
      expect(back.isDeleted, isFalse);
      expect(back.recurringItemId, paid.recurringItemId);
    });

    testWidgets('bringing it back after paying again says it could not', (
      tester,
    ) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id);
      await _tapAndWait(tester, find.text('Deshacer pago'));
      await harness.run(
        tester,
        () => harness.transactions.payRecurring(
          TransactionInput(
            kind: EntryKind.expense,
            amount: const Money(1250000),
            categoryId: paid.categoryId,
            date: LocalDate(2026, 11, 4),
            isFixed: true,
            recurringItemId: paid.recurringItemId,
          ),
        ),
      );

      await _tapAndWait(tester, find.text('Deshacer'));

      expect(
        find.text('No se pudo deshacer. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect((await harness.saved(tester, paid.id)).isDeleted, isTrue);
    });

    testWidgets('editing the amount changes only this payment', (tester) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id);

      await tester.enterText(_amountField, '1300000');
      await tester.pump();
      await _tapAndWait(tester, find.text('Guardar cambios'));

      final updated = await harness.saved(tester, paid.id);
      expect(updated.amount, const Money(1300000));
      expect(updated.isFixed, isTrue);
      expect(updated.recurringItemId, paid.recurringItemId);
      final item = await harness.run(
        tester,
        () => (harness.db.select(
          harness.db.recurringItems,
        )..where((r) => r.id.equals(paid.recurringItemId!))).getSingle(),
      );
      expect(item.amount, 1250000);
    });

    testWidgets('the date picker offers only the days of its month', (
      tester,
    ) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id);

      await tester.tap(find.text('Fecha'));
      await tester.pumpAndSettle();

      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2026, 11));
      expect(picker.lastDate, DateTime(2026, 11, 4));
      expect(picker.initialDate, DateTime(2026, 11, 3));
    });

    testWidgets('without an undo callback there is no Deshacer pago', (
      tester,
    ) async {
      final harness = await _setUp(tester);
      final paid = await _seedPayment(tester, harness);
      await _pumpScreen(tester, harness, id: paid.id, withUndo: false);

      expect(find.text('Deshacer pago'), findsNothing);
      expect(find.text('Eliminar movimiento'), findsNothing);
    });
  });

  testWidgets('a plain expense picks any day up to today', (tester) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    await _pumpScreen(tester, harness, id: saved.id);

    await tester.tap(find.text('Fecha'));
    await tester.pumpAndSettle();

    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.firstDate, DateTime(2000));
    expect(picker.lastDate, DateTime(2026, 11, 4));
  });

  testWidgets('an id that does not exist goes back with a message', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    await _pumpScreen(tester, harness, id: 'missing');

    expect(harness.done, 1);
    expect(find.text('Este movimiento ya no existe.'), findsOneWidget);
  });

  testWidgets('a deleted transaction goes back with a message', (tester) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    await harness.run(tester, () => harness.transactions.delete(saved.id));

    await _pumpScreen(tester, harness, id: saved.id);

    expect(harness.done, 1);
    expect(find.text('Este movimiento ya no existe.'), findsOneWidget);
  });

  testWidgets('deleted elsewhere while editing: saving says it is gone', (
    tester,
  ) async {
    final harness = await _setUp(tester);
    final saved = await _seedExpense(tester, harness);
    await _pumpScreen(tester, harness, id: saved.id);
    await harness.run(tester, () => harness.transactions.delete(saved.id));

    await _tapAndWait(tester, find.text('Guardar cambios'));

    expect(harness.done, 1);
    expect(find.text('Este movimiento ya no existe.'), findsOneWidget);
  });

  testWidgets('a payment at 200 % on a 320 px phone does not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final harness = await _setUp(tester, size: const Size(320, 640));
    final paid = await _seedPayment(tester, harness);

    await _pumpScreen(tester, harness, id: paid.id);
    await tester.scrollUntilVisible(
      find.text('Deshacer pago'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(tester.takeException(), isNull);
  });
}
