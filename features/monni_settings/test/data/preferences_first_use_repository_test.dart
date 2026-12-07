import 'package:flutter_test/flutter_test.dart';
import 'package:monni_settings/monni_settings.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('is not seen on a new device', () async {
    expect(await const PreferencesFirstUseRepository().isSeen(), isFalse);
  });

  test('stays seen after markSeen, also when read again', () async {
    await const PreferencesFirstUseRepository().markSeen();

    expect(await const PreferencesFirstUseRepository().isSeen(), isTrue);
  });

  test('marking it twice is fine', () async {
    const repository = PreferencesFirstUseRepository();
    await repository.markSeen();
    await repository.markSeen();

    expect(await repository.isSeen(), isTrue);
  });
}
