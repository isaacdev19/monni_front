import 'package:app/src/database/database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('delivers a working database and closes it on dispose', () async {
    final container = ProviderContainer.test(
      overrides: [
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
      ],
    );

    final db = container.read(databaseProvider);
    expect(db, same(container.read(databaseProvider)));
    expect(await db.select(db.categories).get(), isEmpty);

    container.dispose();
    await pumpEventQueue();

    await expectLater(
      db.select(db.categories).get(),
      throwsA(isA<StateError>()),
    );
  });
}
