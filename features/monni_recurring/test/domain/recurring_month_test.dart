import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

final _nov = YearMonth(2026, 11);
final _today = LocalDate(2026, 11, 15);

RecurringItem _item(
  String id,
  String name,
  int day, {
  YearMonth? start,
  YearMonth? end,
  bool isActive = true,
}) => RecurringItem(
  id: id,
  name: name,
  kind: EntryKind.expense,
  amount: const Money(100000),
  categoryId: 'home',
  dayOfMonth: day,
  startMonth: start ?? YearMonth(2026, 1),
  endMonth: end,
  isActive: isActive,
);

List<RecurringOccurrence> _list(
  List<RecurringItem> items, {
  Set<String> paid = const {},
  LocalDate? today,
}) => RecurringMonth.occurrences(
  items: items,
  month: _nov,
  today: today ?? _today,
  paidItemIds: paid,
);

List<(String, LocalDate, RecurringStatus)> _rows(
  List<RecurringOccurrence> list,
) => [for (final o in list) (o.item.name, o.dueDate, o.status)];

LocalDate _novDay(int day) => LocalDate(2026, 11, day);

void main() {
  test('overdue first by date, then due today, then pending by date', () {
    final list = _list([
      _item('1', 'Medicina prepagada', 20),
      _item('2', 'Internet hogar', 15),
      _item('3', 'Agua', 10),
      _item('4', 'Seguro', 31),
      _item('5', 'Arriendo', 5),
    ]);

    expect(_rows(list), [
      ('Arriendo', _novDay(5), RecurringStatus.overdue),
      ('Agua', _novDay(10), RecurringStatus.overdue),
      ('Internet hogar', _novDay(15), RecurringStatus.dueToday),
      ('Medicina prepagada', _novDay(20), RecurringStatus.pending),
      ('Seguro', _novDay(30), RecurringStatus.pending),
    ]);
    expect(list.every((o) => o.month == _nov), isTrue);
  });

  test('leaves out what does not apply this month', () {
    final list = _list([
      _item('paused', 'Gimnasio', 3, isActive: false),
      _item('ended', 'Curso', 3, end: YearMonth(2026, 10)),
      _item('later', 'Colegio', 3, start: YearMonth(2026, 12)),
      _item('only', 'Matrícula', 3, start: _nov, end: _nov),
    ]);

    expect(list.map((o) => o.item.id), ['only']);
  });

  test('a paid item keeps «paid» and does not go first', () {
    final list = _list(
      [
        _item('rent', 'Arriendo', 5),
        _item('water', 'Agua', 10),
        _item('power', 'Energía', 20),
      ],
      paid: {'rent'},
    );

    expect(_rows(list), [
      ('Agua', _novDay(10), RecurringStatus.overdue),
      ('Arriendo', _novDay(5), RecurringStatus.paid),
      ('Energía', _novDay(20), RecurringStatus.pending),
    ]);
  });

  test('a paid id of an item that does not apply adds nothing', () {
    expect(_list([], paid: {'ghost'}), isEmpty);
  });

  test('same date and status: by name, without case or accents', () {
    final list = _list([
      _item('1', 'Énfasis', 20),
      _item('2', 'arriendo', 20),
      _item('3', 'Banco', 20),
      _item('4', 'enfermería', 20),
    ]);

    expect(list.map((o) => o.item.name), [
      'arriendo',
      'Banco',
      'Énfasis',
      'enfermería',
    ]);
  });

  test('same date, status and name: by id', () {
    final list = _list([
      _item('b', 'Arriendo', 20),
      _item('a', 'Arriendo', 20),
    ]);

    expect(list.map((o) => o.item.id), ['a', 'b']);
  });

  test('ñ is its own letter: «Uña» after «Una»', () {
    final list = _list([_item('1', 'Uña', 20), _item('2', 'Unb', 20)]);

    expect(list.map((o) => o.item.name), ['Unb', 'Uña']);
  });

  test('a month already gone: every unpaid item is overdue', () {
    final list = RecurringMonth.occurrences(
      items: [_item('rent', 'Arriendo', 5), _item('ins', 'Seguro', 31)],
      month: YearMonth(2026, 10),
      today: _today,
      paidItemIds: const {},
    );

    expect(_rows(list), [
      ('Arriendo', LocalDate(2026, 10, 5), RecurringStatus.overdue),
      ('Seguro', LocalDate(2026, 10, 31), RecurringStatus.overdue),
    ]);
  });

  test('created after its day in its first month: overdue', () {
    final list = _list([_item('new', 'Arriendo', 5, start: _nov)]);

    expect(list.single.status, RecurringStatus.overdue);
  });

  test('nothing to show: an empty list', () {
    expect(_list([]), isEmpty);
  });

  test('the list cannot be changed by the caller', () {
    final list = _list([_item('rent', 'Arriendo', 5)]);

    expect(list.clear, throwsUnsupportedError);
  });
}
