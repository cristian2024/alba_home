import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Las claves en shared_preferences.
abstract final class SoundPreferencesKeys {
  static const String lastSoundId = 'ambient_sounds.last_sound_id';
  static const String volume = 'ambient_sounds.volume';
  static const String timer = 'ambient_sounds.timer';
}

/// [SoundPreferencesRepository] sobre shared_preferences. Pasa
/// `soundPreferencesRepositoryContract`.
///
/// Un valor guardado que ya no vale (un volumen fuera de rango, una opción de
/// apagado que ya no existe) se lee como el de por defecto.
class SharedPreferencesSoundPreferencesRepository implements SoundPreferencesRepository {
  SharedPreferencesSoundPreferencesRepository({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<SoundPreferences> get() async {
    final String? lastSoundId = await _preferences.getString(SoundPreferencesKeys.lastSoundId);
    final int? volume = await _preferences.getInt(SoundPreferencesKeys.volume);
    final String? timer = await _preferences.getString(SoundPreferencesKeys.timer);
    return SoundPreferences(lastSoundId: lastSoundId, volume: _volume(volume), timer: _timer(timer));
  }

  @override
  Future<void> save(SoundPreferences preferences) async {
    final String? lastSoundId = preferences.lastSoundId;
    if (lastSoundId == null) {
      await _preferences.remove(SoundPreferencesKeys.lastSoundId);
    } else {
      await _preferences.setString(SoundPreferencesKeys.lastSoundId, lastSoundId);
    }
    await _preferences.setInt(SoundPreferencesKeys.volume, preferences.volume.percent);
    await _preferences.setString(SoundPreferencesKeys.timer, preferences.timer.name);
  }

  static SoundVolume _volume(int? percent) {
    if (percent == null) {
      return SoundVolume.standard();
    }
    try {
      return SoundVolume(percent);
    } on ArgumentError {
      return SoundVolume.standard();
    }
  }

  static SleepTimerOption _timer(String? name) {
    for (final SleepTimerOption option in SleepTimerOption.values) {
      if (option.name == name) {
        return option;
      }
    }
    return SleepTimerOption.standard;
  }
}
