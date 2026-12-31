# plugin_ambient_sounds

Plugin de los sonidos para dormir de Alba: ocho sonidos en bucle, volumen, apagado automático con bajada del último minuto, la vista de noche y el bloque del reloj.

## Composición

La app registra en el `ServiceLocator`:
- `AudioPlayback` (de `core_audio`), con `AudioPlaybackModule` de `audio_playback_just_audio`. El plugin pide uno propio al iniciarse y lo libera al terminar;
- `SoundPreferencesRepository` (de `ambient_sounds_domain`), con `AmbientSoundsSharedPreferences`;
- opcionalmente `Clock`, `WallClock` (de `wall_clock`) y `EventBus` (de `core_events`). Con el bus, el sonido se para cuando suena una alarma (`AlarmRang`).

Después crea `AmbientSoundsPlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. Su ruta de entrada es `/sounds`.

## Sonidos

Lluvia, olas, ventilador, ruido marrón, viento, chimenea, tormenta y grillos, en el orden de 04.1 (`AmbientSoundCatalog.standard`). Son bucles de 30 s en Ogg Opus, mono a 48 kHz, generados con `tool/generate_sounds.py` (numpy y ffmpeg con libopus):

```bash
python3 tool/generate_sounds.py
```

## Comportamiento

- **Poner un sonido** lo reproduce en bucle con el volumen guardado y una subida de 2 s, y lo recuerda como el último.
- **Tocar el que suena** lo pausa; tocarlo otra vez (o «Seguir») sigue con lo que le quedaba al apagado.
- **Volumen** de 10 a 100 %, de 10 en 10 (40 % al empezar). Se guarda al momento.
- **Apagado automático**: 15, 30 (al empezar) o 45 min, 1 o 2 horas, o no apagar. Cuenta desde que se elige y se guarda. En el último minuto el volumen baja poco a poco hasta parar. El plugin lo comprueba cada 5 s.
- **Si un archivo falta o está dañado**, aviso con «Reintentar» encima de los sonidos (04.5).
- **Una alarma que suena** para el sonido.

## Pantallas

| Ruta | Pantallas | Qué es |
| :--- | :--- | :--- |
| `/sounds` | 04.1, 04.2, 04.5, 04.2n | Los sonidos. Con uno sonando, arriba el nombre (con «sonando» o «en pausa» debajo, para que quepan los nombres largos), el volumen, el apagado y la pausa. De noche, mientras suena, solo el sonido con «Pausa», el apagado y «Cambiar sonido» (que vuelve a la cuadrícula) |
| `/sounds/timer` | 04.3 | Apagar el sonido: las seis opciones y a qué hora se apagará |

Mientras suena, el plugin publica para el reloj el bloque «28 min · Lluvia» (o «Lluvia · Sonando» sin apagado) con prioridad 10, a la izquierda de la alarma (04.4n). Tocarlo abre los sonidos.

Textos en español e inglés con slang. `example/` hace sonar los sonidos de verdad, con las preferencias en memoria, un botón para pasar a la noche y el bloque del reloj.
