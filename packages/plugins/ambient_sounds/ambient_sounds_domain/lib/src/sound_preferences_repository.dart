import 'sound_preferences.dart';

/// Dónde se guardan las preferencias de los sonidos. Toda implementación pasa
/// `soundPreferencesRepositoryContract` de
/// `package:ambient_sounds_domain/testing.dart`.
abstract interface class SoundPreferencesRepository {
  /// Las guardadas, o las de por defecto si aún no hay.
  Future<SoundPreferences> get();

  Future<void> save(SoundPreferences preferences);
}
