# display_control_android

Adaptador de `core_display` para el aparato Android: mantener la pantalla encendida, fijar el brillo de la app y ocultar las barras del sistema.

## Contenido

- `AndroidDisplayControl`: pasa `displayControlContract`. El estado que devuelve `current()` es el último que se pidió, porque la plataforma no siempre deja leerlo y, mientras la app está delante, nadie más lo cambia.
- `DisplayBackend` y `PluginDisplayBackend`: lo que se pide a la plataforma.
  - Pantalla encendida: `wakelock_plus` (`FLAG_KEEP_SCREEN_ON` de la ventana; sin permisos).
  - Brillo: `screen_brightness`, solo el de la app (`setApplicationScreenBrightness`). No toca el brillo del sistema ni necesita `WRITE_SETTINGS`.
  - Modo inmersivo: `SystemChrome.setEnabledSystemUIMode` con `immersiveSticky`. Las barras vuelven un momento al deslizar desde el borde y se ocultan solas.
- `DisplayControlAndroidModule`: registra `DisplayControl` en DI.

No escribe canales propios: los tres son plugins o API de Flutter.

## Uso

```dart
await const DisplayControlAndroidModule().register(locator);
final DisplayControl display = locator.get<DisplayControl>();
await display.setImmersive(true);
```

## Tests

Pasa `displayControlContract` con una plataforma simulada. Lo que hace de verdad en la pantalla se comprueba en el teléfono.

```sh
flutter test
```
