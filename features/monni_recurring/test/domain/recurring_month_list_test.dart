import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

final _nov = YearMonth(2026, 11);
final _today = LocalDate(2026, 11, 15);

RecurringItem _item(
  String id,
  String name,
  int day,
  int pesos, {
  YearMonth? start,
  YearMonth? end,
  bool isActive = true,
}) => RecurringItem(
  id: id,
  name: name,
  kind: EntryKind.expense,
  amount: Money(pesos),
  categoryId: 'cat-$id',
  dayOfMonth: day,
  startMonth: start ?? YearMonth(2026, 1),
  endMonth: end,
  isActive: isActive,
);

/// The four items of Figma 12:426: $ 1.720.200 in all.
final _rent = _item('rent', 'Arriendo', 5, 1250000);
final _internet = _item('internet', 'Internet hogar', 10, 89900);
final _power = _item('power', 'Energía', 15, 142300);
final _health = _item('health', 'Medicina prepagada', 20, 238000);
final _four = [_health, _power, _internet, _rent];

RecurringPayment _paid(
  RecurringItem item,
  int day, {
  int? pesos,
  String? id,
  YearMonth? month,
}) {
  final paidIn = month ?? _nov;
  return RecurringPayment(
    id: id ?? 'pay-${item.id}',
    recurringItemId: item.id,
    amount: Money(pesos ?? item.amount.pesos),
    date: LocalDate(paidIn.year, paidIn.month, day),
    categoryId: item.categoryId,
    note: item.name,
  );
}

RecurringMonthList _build(
  List<RecurringItem> items, {
  List<RecurringPayment> payments = const [],
  YearMonth? month,
  LocalDate? today,
}) => RecurringMonthList.build(
  items: items,
  payments: {for (final p in payments) p.recurringItemId: p},
  month: month ?? _nov,
  today: today ?? _today,
);

List<(String, RecurringStatus)> _pending(RecurringMonthList list) => [
  for (final o in list.pending) (o.item.name, o.status),
];

List<String> _paidNames(RecurringMonthList list) => [
  for (final e in list.paid) e.name,
];

void main() {
  test('four pending: overdue first, then due today, then pending', () {
    final list = _build(_four);

    expect(_pending(list), [
      ('Arriendo', RecurringStatus.overdue),
      ('Internet hogar', RecurringStatus.overdue),
      ('Energía', RecurringStatus.dueToday),
      ('Medicina prepagada', RecurringStatus.pending),
    ]);
    expect(list.pendingCount, 4);
    expect(list.paidCount, 0);
    expect(list.upcomingTotal, const Money(1720200));
    expect(list.paidTotal, Money.zero);
    expect(list.state, RecurringMonthState.hasPending);
    expect(list.month, _nov);
  });

  test('two paid and two pending: totals of Figma 50:1262', () {
    final list = _build(
      _four,
      payments: [_paid(_rent, 3), _paid(_internet, 4)],
    );

    expect(_pending(list), [
      ('Energía', RecurringStatus.dueToday),
      ('Medicina prepagada', RecurringStatus.pending),
    ]);
    expect(_paidNames(list), ['Internet hogar', 'Arriendo']);
    expect(list.pendingCount, 2);
    expect(list.paidCount, 2);
    expect(list.paidTotal, const Money(1339900));
    expect(list.upcomingTotal, const Money(380300));
    expect(list.state, RecurringMonthState.hasPending);
  });

  test('a paid entry keeps the payment, the item and its category', () {
    final payment = _paid(_rent, 3);
    final entry = _build([_rent], payments: [payment]).paid.single;

    expect(entry.payment, payment);
    expect(entry.item, _rent);
    expect(entry.name, 'Arriendo');
    expect(entry.categoryId, 'cat-rent');
  });

  test('everything paid: no pending, «Todo pagado»', () {
    final list = _build(
      _four,
      payments: [for (final (i, item) in _four.indexed) _paid(item, i + 1)],
    );

    expect(list.pending, isEmpty);
    expect(list.paidCount, 4);
    expect(list.upcomingTotal, Money.zero);
    expect(list.paidTotal, const Money(1720200));
    expect(list.state, RecurringMonthState.allPaid);
  });

  test('no items and no payments: noItems', () {
    final list = _build([]);

    expect(list.pending, isEmpty);
    expect(list.paid, isEmpty);
    expect(list.state, RecurringMonthState.noItems);
  });

  test('items, but none due this month and nothing paid: nothingDue', () {
    final list = _build([
      _item('school', 'Colegio', 5, 500000, start: YearMonth(2026, 12)),
    ]);

    expect(list.pending, isEmpty);
    expect(list.state, RecurringMonthState.nothingDue);
  });

  test('an adjusted payment: the real amount counts, the item does not '
      'change', () {
    final list = _build([_rent], payments: [_paid(_rent, 3, pesos: 1300000)]);

    expect(list.paid.single.payment.amount, const Money(1300000));
    expect(list.paidTotal, const Money(1300000));
    expect(list.paid.single.item!.amount, const Money(1250000));
  });

  test('a paused item with a payment: in Pagados, not in Pendientes', () {
    final paused = _item('gym', 'Gimnasio', 2, 90000, isActive: false);

    final list = _build([_rent, paused], payments: [_paid(paused, 2)]);

    expect(_paidNames(list), ['Gimnasio']);
    expect(list.paid.single.item, paused);
    expect(list.paidTotal, const Money(90000));
    expect(list.pending.map((o) => o.item.id), ['rent']);
  });

  test('a deleted item with a payment: in Pagados with the payment note', () {
    final gone = _item('gone', 'Seguro viejo', 2, 70000);

    final list = _build([_rent], payments: [_paid(gone, 2)]);

    final entry = list.paid.single;
    expect(entry.item, isNull);
    expect(entry.name, 'Seguro viejo');
    expect(entry.categoryId, 'cat-gone');
    expect(list.state, RecurringMonthState.hasPending);
  });

  test('a renamed item shows its current name', () {
    final payment = _paid(_rent, 3);
    final renamed = _item('rent', 'Arriendo apto', 5, 1250000);

    expect(_paidNames(_build([renamed], payments: [payment])), [
      'Arriendo apto',
    ]);
  });

  test('a paused item without a payment shows nowhere', () {
    final list = _build([_item('gym', 'Gimnasio', 2, 90000, isActive: false)]);

    expect(list.pending, isEmpty);
    expect(list.paid, isEmpty);
    expect(list.state, RecurringMonthState.nothingDue);
  });

  test('an item that ended the month before does not show', () {
    final list = _build([
      _item('course', 'Curso', 5, 100000, end: YearMonth(2026, 10)),
      _rent,
    ]);

    expect(list.pending.map((o) => o.item.id), ['rent']);
  });

  test('a payment of an item that no longer applies still shows', () {
    final ended = _item('course', 'Curso', 5, 100000, end: YearMonth(2026, 10));

    final list = _build([ended], payments: [_paid(ended, 1)]);

    expect(_paidNames(list), ['Curso']);
    expect(list.state, RecurringMonthState.allPaid);
  });

  test('day 31 in February: the 28th in 2027, the 29th in 2028', () {
    final item = _item('ins', 'Seguro', 31, 50000);

    expect(
      _build(
        [item],
        month: YearMonth(2027, 2),
        today: LocalDate(2027, 2, 1),
      ).pending.single.dueDate,
      LocalDate(2027, 2, 28),
    );
    expect(
      _build(
        [item],
        month: YearMonth(2028, 2),
        today: LocalDate(2028, 2, 1),
      ).pending.single.dueDate,
      LocalDate(2028, 2, 29),
    );
  });

  test('across the new year: due in January 2027, gone in February', () {
    final item = _item(
      'rent',
      'Arriendo',
      5,
      1250000,
      start: YearMonth(2026, 12),
      end: YearMonth(2027, 1),
    );

    final january = _build(
      [item],
      month: YearMonth(2027, 1),
      today: LocalDate(2027, 1, 2),
    );
    expect(january.pending.single.dueDate, LocalDate(2027, 1, 5));
    expect(january.pending.single.status, RecurringStatus.pending);
    expect(
      _build(
        [item],
        month: YearMonth(2027, 2),
        today: LocalDate(2027, 2, 2),
      ).state,
      RecurringMonthState.nothingDue,
    );
  });

  test('a past month: every unpaid item is overdue', () {
    final list = _build(_four, month: YearMonth(2026, 10));

    expect(list.pending.map((o) => o.status).toSet(), {
      RecurringStatus.overdue,
    });
  });

  test('paid on the same day: by name without accents, then by id', () {
    final a = _item('a', 'Énfasis', 5, 1);
    final b = _item('b', 'agua', 5, 1);
    final c = _item('c', 'Banco', 5, 1);

    final list = _build(
      [a, b, c],
      payments: [_paid(a, 3), _paid(b, 3), _paid(c, 3)],
    );

    expect(_paidNames(list), ['agua', 'Banco', 'Énfasis']);

    final twin = _build(
      [],
      payments: [
        _paid(a, 3, id: 'pay-2'),
        _paid(_item('a2', 'Énfasis', 5, 1), 3, id: 'pay-1'),
      ],
    );
    expect(twin.paid.map((e) => e.payment.id), ['pay-1', 'pay-2']);
  });

  test('the lists cannot be changed by the caller', () {
    final list = _build(_four, payments: [_paid(_rent, 3)]);

    expect(list.pending.clear, throwsUnsupportedError);
    expect(list.paid.clear, throwsUnsupportedError);
  });

  test('equal by value', () {
    expect(_build(_four), _build(_four));
    expect(_build(_four), isNot(_build(_four, payments: [_paid(_rent, 3)])));
  });
}
