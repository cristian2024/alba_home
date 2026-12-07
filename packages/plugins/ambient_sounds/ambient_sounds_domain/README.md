# ambient_sounds_domain

Dominio de los sonidos para dormir, en Dart puro.

- `SoundVolume`: el volumen de 04.2, del 10 % al 100 % de 10 en 10, con el 40 % de Penpot por defecto.
- `SleepTimerOption` y `SleepTimer`: el apagado automático de 04.3 (15, 30 y 45 min, 1 y 2 horas o «No apagar»; 30 min por defecto) y la bajada del último minuto «para no despertarte».
- `SoundSession`: qué suena y en qué estado (parado, sonando, en pausa o con fallo, 04.5). La pausa guarda lo que le quedaba al apagado y lo recupera al seguir. Las horas van en UTC.
- `SoundPreferences`: el último sonido, el volumen y el apagado, que se recuerdan entre noches.
- `SoundPreferencesRepository`, con `soundPreferencesRepositoryContract` e `InMemorySoundPreferencesRepository` en `testing.dart`.

Los sonidos se nombran por su identificador (`rain`, `waves`…): sus textos, iconos y audios son del plugin.
