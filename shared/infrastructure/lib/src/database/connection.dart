import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the app's SQLite file, `monni.sqlite`, on Android and iOS.
///
/// It lives in the application support directory, not in Documents, which
/// iOS shows to the user. Web needs `DriftWebOptions` (sqlite3.wasm and the
/// drift worker in `app/web/`); it is not set up yet.
QueryExecutor openMonniConnection() => driftDatabase(
  name: 'monni',
  native: const DriftNativeOptions(
    databaseDirectory: getApplicationSupportDirectory,
  ),
);
