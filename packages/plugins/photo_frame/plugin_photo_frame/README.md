# plugin_photo_frame

Plugin del marco de fotos de Alba: reparte las fotos de una carpeta local (las que llegan por USB a `Alba › Fotos`) como fondo del reloj de día.

## Qué hace

- **Fotos** (`/photos`):
  - Sin permiso para leer la carpeta, el aviso 06.3: «Dar permiso» lo pide (o abre los ajustes del sistema si ya no se puede pedir) y «Ahora no» sale.
  - Con la carpeta vacía, los pasos para copiar por USB y «Buscando fotos nuevas…» (06.1). Las fotos aparecen en unos segundos, sin tocar nada.
  - Con fotos, los ajustes (06.2): cada cuánto cambia la foto, el orden y si el reloj las muestra.
  - En 06.1 y 06.2, «Abrir carpeta» arriba a la derecha abre `Alba › Fotos` en el gestor de archivos, para mover o borrar fotos desde el teléfono. No está en Penpot. Si ninguna app la abre, lo dice abajo.
  - Al volver a la app (de los ajustes del sistema, por ejemplo) mira otra vez el permiso.
- **Intervalo y orden** (`/photos/interval`, `/photos/order`): una ficha por opción, como el apagado de Sonidos (04.3). Penpot no tiene estas pantallas. Intervalos de 1, 5, 15, 30 y 60 minutos; orden al azar, por nombre o las más recientes primero.
- **La foto del reloj**: registra `CurrentPhotoQuery` (de `photo_frame_contract`), que emite la foto que toca o `null` si no hay fotos o no se muestran. De noche el reloj va sobre negro por su cuenta.
- **Ajustes**: registra una `SettingsSummaryQuery` (de `settings_contract`) con el nombre de `PhotoFrameRoutes.base`, el resumen de su fila en el índice: «248 fotos · cada 5 min», «La carpeta está vacía», «No se muestran» o «Sin permiso para verlas».
- Mira cada 15 segundos (`tickEvery`) si toca la foto siguiente y guarda por dónde va, para seguir ahí tras reiniciar.

## Uso

La app registra los adaptadores y crea el plugin antes que el reloj, que toma `CurrentPhotoQuery` al iniciarse:

```dart
await const PhotoSourceLocalFolderModule().register(locator); // PhotoSource y PhotoFolder
await const PhotoFrameSharedPreferences().register(locator); // PhotoFrameRepository
final PhotoFramePlugin photos = PhotoFramePlugin(locator: locator);
await photos.initialize();
```

Toma del `ServiceLocator` `PhotoSource` y `PhotoFrameRepository` (obligatorios) y `Clock` y `PhotoFolder` (opcionales; sin `PhotoFolder` no se ofrece abrir la carpeta). `exitRoute` es adónde se sale de Fotos si no hay pantalla a la que volver (por defecto, `/`).

## Ejemplo

`example/` lee la carpeta `Alba/Fotos` de verdad, con su permiso, y guarda los ajustes en memoria. Abajo muestra la foto que pondría el reloj y cambia entre día y noche.

## Tests

`flutter test`. Los casos de uso, las pantallas y el plugin, con una fuente y un repositorio en memoria, al 100 % de cobertura. El servicio pasa también los tests de contrato de `CurrentPhotoQuery`, y el plugin los de `SettingsSummaryQuery`.
