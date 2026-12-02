import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);
final _today = LocalDate(2026, 11, 15);

/// Counts how many times the month's payments are watched.
final class _CountingPayments implements RecurringPayments {
  _CountingPayments(this._inner);

  final RecurringPayments _inner;
  int watches = 0;

  @override
  Stream<Map<String, RecurringPayment>> watchMonth(YearMonth month) {
    watches++;
    return _inner.watchMonth(month);
  }

  @override
  Future<RecurringPayment> pay({
    required RecurringItem item,
    required Money amount,
    required LocalDate date,
  }) => _inner.pay(item: item, amount: amount, date: date);

  @override
  Future<void> undo(String itemId, YearMonth month) =>
      _inner.undo(itemId, month);
}

final class _Harness {
  _Harness(this.recurring, this.payments);

  final DriftRecurringRepository recurring;
  final _CountingPayments payments;
  final Map<String, RecurringItem> items = {};
  late final Category home;

  WatchRecurringMonth get watch =>
      WatchRecurringMonth(items: recurring, payments: payments);
  MarkRecurringPaid get markPaid => MarkRecurringPaid(payments);
  UndoRecurringPayment get undo => UndoRecurringPayment(payments);

  Future<RecurringItem> add(String name, int day, int pesos) async =>
      items[name] = await recurring.create(
        RecurringItemInput(
          name: name,
          amount: Money(pesos),
          categoryId: home.id,
          dayOfMonth: day,
          startMonth: YearMonth(2026, 1),
        ),
      );
}

Future<_Harness> _harness() async {
  final db = openTestDatabase();
  final clock = steppingClock();
  final categories = DriftCategoryRepository(db, now: clock);
  final transactions = DriftTransactionRepository(
    db,
    categories: categories,
    now: clock,
  );
  final h = _Harness(
    DriftRecurringRepository(db, categories: categories, now: clock),
    _CountingPayments(TransactionRecurringPayments(transactions)),
  );
  h.home = await categories.create(
    name: 'Hogar',
    kind: EntryKind.expense,
    icon: CategoryIcon.house,
  );
  await h.add('Arriendo', 5, 1250000);
  await h.add('Internet hogar', 10, 89900);
  await h.add('Energía', 15, 142300);
  await h.add('Medicina prepagada', 20, 238000);
  return h;
}

/// Pending count, paid count, upcoming total and paid total.
typedef _Shape = (int, int, int, int);

_Shape _shape(RecurringMonthList list) => (
  list.pendingCount,
  list.paidCount,
  list.upcomingTotal.pesos,
  list.paidTotal.pesos,
);

/// Listens to the month list and records each emission's shape.
Future<List<_Shape>> _listen(_Harness h) async {
  final seen = <_Shape>[];
  final subscription = h.watch(_nov, _today).listen((l) => seen.add(_shape(l)));
  addTearDown(subscription.cancel);
  await pumpEventQueue();
  return seen;
}

void main() {
  test('pay and undo move an item between the lists by themselves', () async {
    final h = await _harness();
    final seen = await _listen(h);
    final rent = h.items['Arriendo']!;

    await h.markPaid(item: rent, month: _nov, today: _today);
    await pumpEventQueue();
    await h.undo(itemId: rent.id, month: _nov);
    await pumpEventQueue();

    expect(seen.first, (4, 0, 1720200, 0));
    expect(seen, contains((3, 1, 470200, 1250000)));
    expect(seen.last, (4, 0, 1720200, 0));

    final list = await h.watch(_nov, _today).first;
    expect(list.pending.first.item.id, rent.id);
    expect(list.pending.first.status, RecurringStatus.overdue);
    expect(list.pending.first.dueDate, LocalDate(2026, 11, 5));
  });

  test('an adjusted payment: Pagado este mes uses the real amount', () async {
    final h = await _harness();

    await h.markPaid(
      item: h.items['Arriendo']!,
      month: _nov,
      today: _today,
      paidAmount: const Money(1300000),
    );

    final list = await h.watch(_nov, _today).first;
    expect(list.paidTotal, const Money(1300000));
    expect(list.paid.single.payment.amount, const Money(1300000));
    expect(list.paid.single.item!.amount, const Money(1250000));
  });

  test(
    'pausing an unpaid item takes it out; a paid one stays in Pagados',
    () async {
      final h = await _harness();
      final rent = h.items['Arriendo']!;
      final power = h.items['Energía']!;
      await h.markPaid(item: rent, month: _nov, today: _today);

      await h.recurring.pause(power.id);
      await h.recurring.pause(rent.id);

      final list = await h.watch(_nov, _today).first;
      expect(list.pending.map((o) => o.item.name), [
        'Internet hogar',
        'Medicina prepagada',
      ]);
      expect(list.paid.single.name, 'Arriendo');
      expect(list.paid.single.item!.isActive, isFalse);
      expect(list.paidTotal, const Money(1250000));
    },
  );

  test('deleting a paid item keeps it in Pagados with its name', () async {
    final h = await _harness();
    final rent = h.items['Arriendo']!;
    await h.markPaid(item: rent, month: _nov, today: _today);

    await h.recurring.delete(rent.id);

    final list = await h.watch(_nov, _today).first;
    expect(list.paid.single.item, isNull);
    expect(list.paid.single.name, 'Arriendo');
    expect(list.pendingCount, 3);
  });

  test(
    'editing the usual amount changes Próximos pagos, not what was paid',
    () async {
      final h = await _harness();
      final rent = h.items['Arriendo']!;
      final health = h.items['Medicina prepagada']!;
      await h.markPaid(item: rent, month: _nov, today: _today);
      RecurringItemInput withAmount(RecurringItem item, int pesos) =>
          RecurringItemInput(
            name: item.name,
            amount: Money(pesos),
            categoryId: item.categoryId,
            dayOfMonth: item.dayOfMonth,
            startMonth: item.startMonth,
          );

      await h.recurring.update(rent.id, withAmount(rent, 1400000));
      await h.recurring.update(health.id, withAmount(health, 250000));

      final list = await h.watch(_nov, _today).first;
      expect(list.paidTotal, const Money(1250000));
      expect(list.upcomingTotal, const Money(89900 + 142300 + 250000));
    },
  );

  test('everything paid: allPaid; with no items at all: noItems', () async {
    final h = await _harness();
    for (final item in h.items.values) {
      await h.markPaid(item: item, month: _nov, today: _today);
    }

    final paid = await h.watch(_nov, _today).first;
    expect(paid.state, RecurringMonthState.allPaid);
    expect(paid.paidTotal, const Money(1720200));

    for (final item in h.items.values) {
      await h.undo(itemId: item.id, month: _nov);
      await h.recurring.delete(item.id);
    }
    expect(
      (await h.watch(_nov, _today).first).state,
      RecurringMonthState.noItems,
    );
  });

  test('one payments query per month, whatever the number of items', () async {
    final h = await _harness();
    for (var i = 0; i < 20; i++) {
      await h.add('Extra $i', 1 + i, 1000);
    }

    final list = await h.watch(_nov, _today).first;

    expect(list.pendingCount, 24);
    expect(h.payments.watches, 1);
  });
}
