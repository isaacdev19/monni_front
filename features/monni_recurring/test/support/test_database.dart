import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';

/// A fresh in-memory database, closed after the test.
MonniDatabase openTestDatabase() {
  final db = MonniDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  return db;
}

/// A clock that moves one second forward on every read.
DateTime Function() steppingClock() {
  var time = DateTime.utc(2026, 11, 30, 12);
  return () => time = time.add(const Duration(seconds: 1));
}
