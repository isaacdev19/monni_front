import 'package:monni_settings/monni_settings.dart';

/// [FirstUseRepository] in memory. By default the steps were already seen,
/// so the app opens on Inicio.
final class FakeFirstUseRepository implements FirstUseRepository {
  FakeFirstUseRepository({
    this.seen = true,
    this.failsToRead = false,
    this.failsToWrite = false,
  });

  bool seen;
  final bool failsToRead;
  final bool failsToWrite;
  int writes = 0;

  @override
  Future<bool> isSeen() async {
    if (failsToRead) throw Exception('cannot read');
    return seen;
  }

  @override
  Future<void> markSeen() async {
    writes++;
    if (failsToWrite) throw Exception('cannot write');
    seen = true;
  }
}
