/// Dobles de prueba y tests de contrato de `ambient_sounds_domain`.
library;

import 'ambient_sounds_domain.dart';

export 'src/testing/sound_preferences_repository_contract.dart';

/// [SoundPreferencesRepository] en memoria. Cumple
/// `soundPreferencesRepositoryContract`.
class InMemorySoundPreferencesRepository implements SoundPreferencesRepository {
  InMemorySoundPreferencesRepository({SoundPreferences? preferences}) : _preferences = preferences;

  SoundPreferences? _preferences;

  /// Cuántas veces se guardó.
  int saves = 0;

  @override
  Future<SoundPreferences> get() async => _preferences ?? SoundPreferences();

  @override
  Future<void> save(SoundPreferences preferences) async {
    _preferences = preferences;
    saves++;
  }
}
