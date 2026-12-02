import 'dart:async';

import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  group('combineLatest3', () {
    late StreamController<int> a;
    late StreamController<String> b;
    late StreamController<bool?> c;

    setUp(() {
      a = StreamController<int>();
      b = StreamController<String>();
      c = StreamController<bool?>();
    });

    Stream<String> combined() => combineLatest3(
      a.stream,
      b.stream,
      c.stream,
      (int x, String y, bool? z) => '$x$y$z',
    );

    test('emits only once every stream has a value, null included', () async {
      final values = <String>[];
      final subscription = combined().listen(values.add);

      a.add(1);
      b.add('x');
      await pumpEventQueue();
      expect(values, isEmpty);

      c.add(null);
      await pumpEventQueue();
      expect(values, ['1xnull']);
      await subscription.cancel();
    });

    test('emits again when any stream changes', () async {
      final values = <String>[];
      final subscription = combined().listen(values.add);

      a.add(1);
      b.add('x');
      c.add(true);
      await pumpEventQueue();
      b.add('y');
      a.add(2);
      await pumpEventQueue();

      expect(values, ['1xtrue', '1ytrue', '2ytrue']);
      await subscription.cancel();
    });

    test('passes errors through', () async {
      final errors = <Object>[];
      final subscription = combined().listen((_) {}, onError: errors.add);

      b.addError(StateError('disk'));
      await pumpEventQueue();

      expect(errors.single, isA<StateError>());
      await subscription.cancel();
    });

    test('closes when every stream closes', () async {
      var done = false;
      combined().listen((_) {}, onDone: () => done = true);

      await a.close();
      await b.close();
      await pumpEventQueue();
      expect(done, isFalse);

      await c.close();
      await pumpEventQueue();
      expect(done, isTrue);
    });

    test('cancelling cancels every source', () async {
      final subscription = combined().listen((_) {});
      await pumpEventQueue();
      expect([
        a.hasListener,
        b.hasListener,
        c.hasListener,
      ], everyElement(isTrue));

      await subscription.cancel();

      expect([
        a.hasListener,
        b.hasListener,
        c.hasListener,
      ], everyElement(isFalse));
    });
  });

  test('combineLatest2 combines two streams', () async {
    final result = combineLatest2(
      Stream.value(2),
      Stream.value(3),
      (int x, int y) => x * y,
    );

    expect(await result.first, 6);
  });
}
