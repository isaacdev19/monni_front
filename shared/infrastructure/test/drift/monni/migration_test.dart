import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

import 'generated/schema.dart';

/// Checks the Dart tables against the exported schemas in
/// `drift_schemas/monni/`. Fails when a table changes without bumping
/// `schemaVersion` and running `dart run drift_dev make-migrations`.
///
/// Add an upgrade test here for every new version.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('the Dart tables match the latest exported schema', () async {
    // Created from the Dart tables (onCreate), then compared with the
    // exported JSON of the same version.
    final db = MonniDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);
  });
}
