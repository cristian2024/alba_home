import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:core_di/core_di.dart';

import 'shared_preferences_sound_preferences_repository.dart';

/// Registra [SoundPreferencesRepository] sobre shared_preferences.
class AmbientSoundsSharedPreferences implements DependencyModule {
  const AmbientSoundsSharedPreferences();

  @override
  Future<void> register(ServiceLocator services) async =>
      services.registerSingleton<SoundPreferencesRepository>(SharedPreferencesSoundPreferencesRepository());
}
