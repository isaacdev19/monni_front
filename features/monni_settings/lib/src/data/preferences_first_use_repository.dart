import 'package:monni_settings/src/domain/first_use_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [FirstUseRepository] on the device preferences.
final class PreferencesFirstUseRepository implements FirstUseRepository {
  /// Creates the repository.
  const PreferencesFirstUseRepository();

  static const String _key = 'first_use_seen';

  @override
  Future<bool> isSeen() async =>
      await SharedPreferencesAsync().getBool(_key) ?? false;

  @override
  Future<void> markSeen() => SharedPreferencesAsync().setBool(_key, true);
}
