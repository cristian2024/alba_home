# audio_playback_just_audio

Adaptador de `core_audio` sobre `just_audio`. La app elige `AudioPlaybackModule`, que registra `AudioPlayback` como fábrica: cada vez que se pide da un reproductor nuevo, y quien lo pide lo libera con `dispose()`.

- Reproduce assets de Flutter (`packages/<paquete>/assets/...`) con volumen y bucle.
- Los fundidos suben o bajan el volumen en 20 pasos repartidos en la duración pedida; una orden nueva corta el fundido en curso.
- Un asset que no se puede cargar lanza `AudioPlaybackException` y deja el reproductor en silencio.

`just_audio` va detrás de `AudioBackend`: los tests pasan `audioPlaybackContract` con un reproductor simulado. La prueba real se hace en el teléfono.
