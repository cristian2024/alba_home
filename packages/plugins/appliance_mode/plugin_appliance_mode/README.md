# plugin_appliance_mode

Plugin del modo aparato de Alba (fase 5 de `PLAN.md`): que el teléfono se comporte como un reloj y no como un teléfono. No tiene pantallas.

## Qué hace

- Al iniciarse oculta las barras del sistema (modo inmersivo). Al deslizar desde el borde vuelven un momento y se ocultan solas.
- Mientras el teléfono está enchufado (cargando, lleno o enchufado sin cargar), la pantalla no se apaga. Desenchufado, se apaga sola como en cualquier app, para no vaciar la batería.
- Al liberarse deja la pantalla como la tendría cualquier app.

La regla cabe en `ApplianceModeService`, dentro del plugin: un paquete de dominio aparte para una sola comprobación costaría más de lo que aporta.

## Uso

```dart
await const DisplayControlAndroidModule().register(locator); // DisplayControl
await const BatteryReaderModule().register(locator);        // BatteryReader
final ApplianceModePlugin plugin = ApplianceModePlugin(locator: locator);
await plugin.initialize();
```

Toma del `ServiceLocator` `DisplayControl` (obligatorio) y `BatteryReader` (opcional: sin él, la pantalla siempre queda encendida, porque Alba vive enchufada).

## Ejemplo

`example/` usa la pantalla de verdad y una batería simulada que se enchufa y desenchufa con un botón.

## Tests

```sh
flutter test
```
