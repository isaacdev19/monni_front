import 'dart:async';

/// The latest value of [a] and of [b] through [combine], every time either
/// emits once both have. Errors pass through; it closes when both close.
Stream<T> combineLatest2<A, B, T>(
  Stream<A> a,
  Stream<B> b,
  T Function(A a, B b) combine,
) => _combineAll([a, b], (values) => combine(values[0] as A, values[1] as B));

/// Like [combineLatest2] for three streams.
Stream<T> combineLatest3<A, B, C, T>(
  Stream<A> a,
  Stream<B> b,
  Stream<C> c,
  T Function(A a, B b, C c) combine,
) => _combineAll([
  a,
  b,
  c,
], (values) => combine(values[0] as A, values[1] as B, values[2] as C));

/// Listens to every stream while the result is listened to: it emits once
/// each has a value (null counts as one) and again on every new value.
/// Pausing, resuming and cancelling reach every source.
Stream<T> _combineAll<T>(
  List<Stream<Object?>> sources,
  T Function(List<Object?> values) combine,
) {
  late final StreamController<T> controller;
  final subscriptions = <StreamSubscription<Object?>>[];
  final values = List<Object?>.filled(sources.length, null);
  final hasValue = List<bool>.filled(sources.length, false);
  var open = sources.length;

  controller = StreamController<T>(
    onListen: () {
      for (final (index, source) in sources.indexed) {
        subscriptions.add(
          source.listen(
            (value) {
              values[index] = value;
              hasValue[index] = true;
              if (hasValue.every((has) => has)) {
                controller.add(combine(List.unmodifiable(values)));
              }
            },
            onError: controller.addError,
            onDone: () {
              if (--open == 0) unawaited(controller.close());
            },
          ),
        );
      }
    },
    onPause: () {
      for (final subscription in subscriptions) {
        subscription.pause();
      }
    },
    onResume: () {
      for (final subscription in subscriptions) {
        subscription.resume();
      }
    },
    onCancel: () => Future.wait([
      for (final subscription in subscriptions) subscription.cancel(),
    ]),
  );
  return controller.stream;
}
