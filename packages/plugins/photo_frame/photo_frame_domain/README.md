# photo_frame_domain

Dominio del marco de fotos en Dart puro: cada cuánto cambia la foto, en qué orden pasan y cuál toca en cada momento.

## Contenido

- `PhotoInterval`: cada 1, 5, 15, 30 o 60 minutos (por defecto, 5).
- `PhotoOrder`: al azar (por defecto), por nombre o las más recientes primero.
- `PhotoFrameSettings`: intervalo, orden y si el reloj muestra las fotos (06.2).
- `SlideshowProgress`: la foto que se ve, desde cuándo (UTC) y en qué vuelta va.
- `Slideshow`: `arrange` ordena las fotos (al azar, barajadas igual dentro de una vuelta para que reiniciar no cambie el orden) y `advance` dice qué foto toca a una hora dada. Pasado el intervalo, toca la siguiente; tras la última, otra vuelta sin repetir la última foto. Si la foto que se veía se borró, vuelve a la primera.
- `PhotoFrameRepository`: dónde se guardan los ajustes y por dónde va la presentación.

Las fotos (`PhotoFile`) vienen de `core_photo_source`. Su `id` es el nombre del archivo, así que la presentación sigue reconociéndolas aunque se reinstale la app.

## Uso

```dart
final SlideshowStep step = Slideshow.advance(
  photos: photos,
  settings: await repository.getSettings(),
  progress: await repository.getProgress(),
  now: clock.nowUtc(),
);
await repository.saveProgress(step.progress);
```

## Tests

`package:photo_frame_domain/testing.dart` trae `photoFrameRepositoryContract`, que toda implementación debe pasar, e `InMemoryPhotoFrameRepository`.

```sh
dart test
```
