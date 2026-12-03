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

const _money = MoneyFormat();
final _nov = YearMonth(2026, 11);
final _l10n = lookupAppLocalizations(const Locale('es'));

/// Counts payments and can fail the first ones or hold them.
final class _Payments implements RecurringPayments {
  _Payments(this._inner);

  final RecurringPayments _inner;
  int pays = 0;
  int failuresLeft = 0;
  Completer<void>? gate;

  @override
  Stream<Map<String, RecurringPayment>> watchMonth(YearMonth month) =>
      _inner.watchMonth(month);

  @override
  Future<RecurringPayment> pay({
    required RecurringItem item,
    required Money amount,
    required LocalDate date,
  }) async {
    pays++;
    await gate?.future;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError('disk full');
    }
    return _inner.pay(item: item, amount: amount, date: date);
  }

  @override
  Future<void> undo(String itemId, YearMonth month) =>
      _inner.undo(itemId, month);
}

final class _Harness {
  _Harness(this.categories, this.recurring, this.payments);

  final DriftCategoryRepository categories;
  final DriftRecurringRepository recurring;
  final _Payments payments;
  late RecurringItem rent;
}

Future<_Harness> _harness(
  WidgetTester tester, {
  String name = 'Arriendo',
  int pesos = 1250000,
}) async {
  late _Harness h;
  await tester.runAsync(() async {
    final db = openTestDatabase();
    final clock = steppingClock();
    final categories = DriftCategoryRepository(db, now: clock);
    final transactions = DriftTransactionRepository(
      db,
      categories: categories,
      now: clock,
    );
    h = _Harness(
      categories,
      DriftRecurringRepository(db, categories: categories, now: clock),
      _Payments(TransactionRecurringPayments(transactions)),
    );
    final home = await categories.create(
      name: 'Hogar',
      kind: EntryKind.expense,
      icon: CategoryIcon.house,
    );
    h.rent = await h.recurring.create(
      RecurringItemInput(
        name: name,
        amount: Money(pesos),
        categoryId: home.id,
        dayOfMonth: 5,
        startMonth: YearMonth(2026, 1),
      ),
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

/// The Gastos fijos screen with «Confirmar pago» already open on the
/// harness item.
Future<void> _open(
  WidgetTester tester,
  _Harness h, {
  Size size = const Size(390, 900),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RecurringScreen(
        watchMonth: WatchRecurringMonth(
          items: h.recurring,
          payments: h.payments,
        ),
        categories: h.categories,
        markPaid: MarkRecurringPaid(h.payments),
        undo: UndoRecurringPayment(h.payments),
        onOpenRoute: (_) {},
        today: () => LocalDate(2026, 11, 15),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.text('Marcar pagado'));
  await _settle(tester);
}

Finder get _sheet => find.byType(RecurringPaySheet);

Finder get _confirm =>
    find.descendant(of: _sheet, matching: find.byType(MonniPrimaryButton));

MonniPrimaryButton _button(WidgetTester tester) =>
    tester.widget<MonniPrimaryButton>(_confirm);

Future<void> _toggle(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: _sheet, matching: find.byType(MonniSwitch)),
  );
  await _settle(tester);
}

Future<void> _confirmTap(WidgetTester tester) async {
  await tester.tap(_confirm);
  await _settle(tester);
}

/// The live payments of November.
Future<Map<String, RecurringPayment>> _paid(
  WidgetTester tester,
  _Harness h,
) async => (await tester.runAsync(() => h.payments.watchMonth(_nov).first))!;

TextField _field(WidgetTester tester) => tester.widget<TextField>(
  find.descendant(of: _sheet, matching: find.byType(TextField)),
);

void main() {
  testWidgets('shows the name, the usual amount and the switch off', (
    tester,
  ) async {
    final h = await _harness(tester);
    await _open(tester, h);

    expect(find.text('Confirmar pago de'), findsOneWidget);
    expect(
      find.descendant(of: _sheet, matching: find.text('Arriendo')),
      findsOneWidget,
    );
    expect(find.text('Valor habitual'), findsOneWidget);
    expect(
      find.descendant(
        of: _sheet,
        matching: find.text(_money.format(const Money(1250000))),
      ),
      findsOneWidget,
    );
    expect(find.text('¿El valor cambió este mes?'), findsOneWidget);
    expect(
      find.text('El cambio se aplicará solo a noviembre.'),
      findsOneWidget,
    );
    expect(tester.widget<MonniSwitch>(find.byType(MonniSwitch)).value, isFalse);
    expect(find.byType(MonniAmountBox), findsNothing);
    expect(_button(tester).label, 'Confirmar pago');
    expect(_button(tester).onPressed, isNotNull);
  });

  testWidgets('not adjusted: pays the usual amount and closes', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h);

    await _confirmTap(tester);

    expect(_sheet, findsNothing);
    expect((await _paid(tester, h))[h.rent.id]!.amount, const Money(1250000));
  });

  testWidgets('adjusted: starts with the usual amount, pays what was typed, '
      'and the usual amount stays', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h);

    await _toggle(tester);

    expect(find.byType(MonniAmountBox), findsOneWidget);
    expect(_field(tester).controller!.text, '1.250.000');
    expect(_field(tester).focusNode!.hasFocus, isTrue);
    expect(
      find.text('Tu valor habitual seguirá siendo $_usual.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '1300000');
    await tester.pump();
    expect(_field(tester).controller!.text, '1.300.000');

    await _confirmTap(tester);

    expect(_sheet, findsNothing);
    expect((await _paid(tester, h))[h.rent.id]!.amount, const Money(1300000));
    final kept = await tester.runAsync(() => h.recurring.findById(h.rent.id));
    expect(kept!.amount, const Money(1250000));
    await tester.tap(find.text('Pagados'));
    await _settle(tester);
    expect(
      tester.widget<MonniFixedCard>(find.byType(MonniFixedCard)).amount,
      _money.format(const Money(1300000)),
    );
  });

  for (final (label, text) in [('0', '0'), ('empty', '')]) {
    testWidgets('error with $label: message instead of the note, button '
        'disabled', (tester) async {
      final h = await _harness(tester);
      await _open(tester, h);
      await _toggle(tester);

      await tester.enterText(find.byType(TextField), text);
      await tester.pump();

      final error = find.text('Escribe un monto mayor a 0');
      expect(error, findsOneWidget);
      expect(
        tester.widget<Text>(error).style!.color,
        MonniColors.light.status.dangerText,
      );
      expect(find.textContaining('Tu valor habitual'), findsNothing);
      expect(_button(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '5');
      await tester.pump();
      expect(error, findsNothing);
      expect(_button(tester).onPressed, isNotNull);
    });
  }

  testWidgets('turning the switch off drops what was typed; on again starts '
      'from the usual amount', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h);
    await _toggle(tester);
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();

    await _toggle(tester);
    expect(find.byType(MonniAmountBox), findsNothing);
    expect(_button(tester).onPressed, isNotNull);

    await _toggle(tester);
    expect(_field(tester).controller!.text, '1.250.000');
    expect(find.text('Escribe un monto mayor a 0'), findsNothing);
  });

  testWidgets('closing with the x, a tap outside or back pays nothing', (
    tester,
  ) async {
    final h = await _harness(tester);
    await _open(tester, h);

    await tester.tap(find.bySemanticsLabel('Cerrar'));
    await _settle(tester);
    expect(_sheet, findsNothing);

    await tester.tap(find.text('Marcar pagado'));
    await _settle(tester);
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);
    expect(_sheet, findsNothing);

    await tester.tap(find.text('Marcar pagado'));
    await _settle(tester);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(_sheet, findsNothing);

    expect(await _paid(tester, h), isEmpty);
    expect(h.payments.pays, 0);
  });

  testWidgets('a double tap makes one payment; while saving the sheet stays '
      'and shows a spinner', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h);
    h.payments.gate = Completer<void>();

    await tester.tap(_confirm);
    await tester.pump();
    await tester.tap(_confirm, warnIfMissed: false);
    await tester.pump();

    expect(_button(tester).isLoading, isTrue);
    await tester.binding.handlePopRoute();
    // Long enough for a closing sheet to be gone (the spinner never
    // settles, so no pumpAndSettle here).
    await tester.pump(const Duration(seconds: 1));
    expect(_sheet, findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 1));
    expect(_sheet, findsOneWidget);

    h.payments.gate!.complete();
    await _settle(tester);

    expect(h.payments.pays, 1);
    expect(_sheet, findsNothing);
    expect(await _paid(tester, h), hasLength(1));
  });

  testWidgets('a failed save keeps the sheet open with a message; trying '
      'again pays', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h);
    h.payments.failuresLeft = 1;

    await _confirmTap(tester);

    expect(_sheet, findsOneWidget);
    expect(find.text(_l10n.recurringMarkPaidError), findsOneWidget);
    expect(_button(tester).onPressed, isNotNull);
    expect(_button(tester).isLoading, isFalse);

    await _confirmTap(tester);

    expect(_sheet, findsNothing);
    expect(await _paid(tester, h), hasLength(1));
  });

  testWidgets('with the keyboard open the field and the button stay in '
      'view', (tester) async {
    final h = await _harness(tester);
    await _open(tester, h, size: const Size(390, 700));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);

    await _toggle(tester);

    final screen = Offset.zero & const Size(390, 700 - 320);
    for (final finder in [find.byType(TextField), _confirm]) {
      expect(screen.contains(tester.getCenter(finder)), isTrue);
    }
    expect(_confirm.hitTestable(), findsOneWidget);
  });

  testWidgets('200 % font on a 320 px phone: a long name and a huge amount '
      'fit, adjusted and with an error', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await _harness(
      tester,
      name: 'Medicina prepagada familiar odontológica',
      pesos: 999999999999,
    );
    await _open(tester, h, size: const Size(320, 1600));
    expect(tester.takeException(), isNull);

    await _toggle(tester);
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('screen readers: the sheet is named, the switch and the field '
      'are labelled, the error is live', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await _harness(tester);
    await _open(tester, h);

    expect(find.bySemanticsLabel('Confirmar pago de Arriendo'), findsWidgets);
    expect(
      find.bySemanticsLabel(
        '¿El valor cambió este mes? El cambio se aplicará solo a noviembre.',
      ),
      findsOneWidget,
    );

    await _toggle(tester);
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();

    final field = tester
        .getSemantics(find.byType(TextField))
        .getSemanticsData();
    expect(field.label, contains('Valor pagado este mes'));
    expect(field.hint, 'Escribe un monto mayor a 0');
    expect(field.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });
}

final String _usual = _money.format(const Money(1250000));
