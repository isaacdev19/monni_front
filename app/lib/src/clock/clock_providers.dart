import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Today's calendar day on the device. Screens use it for the month shown,
/// «Hoy» and «Ayer»; tests override it with a fixed day.
final Provider<LocalDate Function()> todayProvider =
    Provider<LocalDate Function()>((ref) => LocalDate.today);

/// The current instant, for `createdAt` and `updatedAt`. Tests override it
/// so the order of rows saved on the same day is stable.
final Provider<DateTime Function()> nowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
