import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `<area><Screen><Element>` in lowerCamelCase. The area is a feature name
/// without `monni_`, or `app`, `common` or `shell`.
final _keyConvention = RegExp(
  '^(app|common|shell|home|transactions|budget|recurring|categories|settings)'
  r'[A-Z][A-Za-z0-9]*$',
);

void main() {
  // Tests run from the package root.
  final arb = jsonDecode(
    File('lib/arb/app_es.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  final messages = {
    for (final MapEntry(:key, :value) in arb.entries)
      if (!key.startsWith('@')) key: value,
  };

  test('the template is Spanish and has messages', () {
    expect(arb['@@locale'], 'es');
    expect(messages, isNotEmpty);
  });

  test('no message is empty', () {
    for (final MapEntry(:key, :value) in messages.entries) {
      expect(value, isA<String>(), reason: key);
      expect((value as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('every key follows the naming convention', () {
    for (final key in messages.keys) {
      expect(key, matches(_keyConvention), reason: key);
    }
  });

  test('every key has a description', () {
    for (final key in messages.keys) {
      final meta = arb['@$key'];
      expect(meta, isA<Map<String, dynamic>>(), reason: '@$key is missing');
      final description = (meta as Map<String, dynamic>)['description'];
      expect(description, isA<String>(), reason: key);
      expect((description as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('every metadata entry belongs to a message', () {
    for (final key in arb.keys.where((k) => k.startsWith('@'))) {
      if (key.startsWith('@@')) continue;
      expect(messages, contains(key.substring(1)), reason: key);
    }
  });
}
