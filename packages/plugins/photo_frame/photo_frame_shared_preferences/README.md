# photo_frame_shared_preferences

Adaptador de `PhotoFrameRepository` (de `photo_frame_domain`) sobre shared_preferences. Son pocos datos y sin consultas, así que no hace falta una base de datos.

## Contenido

- `SharedPreferencesPhotoFrameRepository`: guarda el intervalo, el orden, si se muestran las fotos y por dónde va la presentación (la foto, desde cuándo en milisegundos UTC y la vuelta). Lo que ya no vale se lee como el valor por defecto.
- `PhotoFrameSharedPreferences`: registra el repositorio en DI.

## Tests

Pasa `photoFrameRepositoryContract` sobre las preferencias en memoria de `shared_preferences_platform_interface`.

```sh
flutter test
```
