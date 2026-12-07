import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:ambient_sounds_shared_preferences/ambient_sounds_shared_preferences.dart';
import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

  soundPreferencesRepositoryContract(
    'SharedPreferencesSoundPreferencesRepository',
    create: () async => SharedPreferencesSoundPreferencesRepository(),
  );

  test('lo que ya no vale se lee como lo de por defecto', () async {
    final SharedPreferencesAsync preferences = SharedPreferencesAsync();
    await preferences.setString(SoundPreferencesKeys.lastSoundId, 'rain');
    await preferences.setInt(SoundPreferencesKeys.volume, 45);
    await preferences.setString(SoundPreferencesKeys.timer, 'minutes90');

    final SoundPreferences read = await SharedPreferencesSoundPreferencesRepository(preferences: preferences).get();

    expect(read, SoundPreferences(lastSoundId: 'rain'));
  });

  test('el módulo registra el repositorio', () async {
    final ServiceLocator services = ServiceLocator();
    await const AmbientSoundsSharedPreferences().register(services);

    expect(services.get<SoundPreferencesRepository>(), isA<SharedPreferencesSoundPreferencesRepository>());
    await services.reset();
  });
}
