# core_photo_source

Contrato de una fuente de fotos locales, por ejemplo la carpeta a la que llegan las fotos por USB, con su permiso de lectura. Dart puro. Lo usa el marco de fotos; el adaptador real es `photo_source_local_folder`.

## Contenido

- `PhotoSource`: `access()`, `requestAccess()` (si el sistema ya no muestra la petición, abre sus ajustes) y `watchPhotos()`, que emite las fotos al suscribirse y en cada cambio, ordenadas por `id` y sin repetir listas iguales. Sin permiso, la lista está vacía.
- `PhotoFile`: `id` (el nombre relativo a la carpeta, estable aunque se reinstale la app), `path` y `modifiedAt` en UTC.
- `PhotoAccess`: `granted`, `denied` y `blocked` (hay que darlo en los ajustes del sistema).
- `PhotoFolder`: `open()` abre la carpeta de las fotos en el gestor de archivos del aparato y devuelve `false` si ninguna app puede. No trae tests de contrato: solo pide a otra app que la abra, y eso se comprueba en el aparato.

## Uso

```dart
if (!(await source.access()).isGranted) {
  await source.requestAccess();
}
source.watchPhotos().listen((List<PhotoFile> photos) {
  // Repartir la presentación.
});
```

## Tests

`package:core_photo_source/testing.dart` trae `photoSourceContract`, que toda implementación debe pasar con su `PhotoSourceFixture`, e `InMemoryPhotoSource`, cuyas fotos y permiso fija el test, e `InMemoryPhotoFolder`, que cuenta las veces que se abre la carpeta.

```sh
dart test
```
