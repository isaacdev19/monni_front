import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_settings/monni_settings.dart';

/// Where this device remembers that the first-use steps were finished.
final Provider<FirstUseRepository> firstUseRepositoryProvider =
    Provider<FirstUseRepository>(
      (ref) => const PreferencesFirstUseRepository(),
    );

/// Whether the first-use steps are already behind. `bootstrap` loads it
/// before the first frame, so the router reads it without waiting.
final NotifierProvider<FirstUseSeen, bool> firstUseSeenProvider =
    NotifierProvider<FirstUseSeen, bool>(FirstUseSeen.new);

/// Holds the flag in memory over the [FirstUseRepository].
///
/// The steps are only help, so a storage failure never blocks the app.
class FirstUseSeen extends Notifier<bool> {
  @override
  bool build() => true;

  /// Reads the flag. If it cannot be read, the steps count as seen.
  Future<void> load() async {
    try {
      state = await ref.read(firstUseRepositoryProvider).isSeen();
    } catch (_) {
      state = true;
    }
  }

  /// Marks the steps as seen right away and saves it. If it cannot be
  /// saved, they show again on the next launch.
  Future<void> finish() async {
    state = true;
    try {
      await ref.read(firstUseRepositoryProvider).markSeen();
    } catch (_) {
      // Seen in memory: this session goes on.
    }
  }
}
