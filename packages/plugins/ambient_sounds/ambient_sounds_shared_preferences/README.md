# ambient_sounds_shared_preferences

Adaptador de `SoundPreferencesRepository` (de `ambient_sounds_domain`) sobre `shared_preferences`, con su API asíncrona (`SharedPreferencesAsync`).

- Guarda el último sonido, el volumen y el apagado en tres claves `ambient_sounds.*`.
- Lo que ya no vale (un volumen fuera de rango, una opción de apagado que ya no existe) se lee como el valor por defecto.
- `AmbientSoundsSharedPreferences` es el módulo que registra el repositorio; lo elige la app.

Pasa `soundPreferencesRepositoryContract`. Los tests usan el almacén en memoria de `shared_preferences_platform_interface`.
