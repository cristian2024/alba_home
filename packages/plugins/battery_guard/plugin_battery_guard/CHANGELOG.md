# Changelog

## 0.1.1 - 2026-12-07

### Corregido

- Al enchufar con «Avisos de batería» abierta encima de la batería crítica, se cerraba la pantalla de los avisos y quedaba la crítica en blanco. Ahora la crítica solo se cierra cuando está delante: deja los avisos y se cierra al volver a ella.
- La crítica abierta sin nada pendiente se cierra en vez de quedarse en blanco.

## 0.1.0 - 2026-12-05

### Añadido

- `BatteryGuardPlugin`: avisos de batería para el reloj.
  - Batería crítica a pantalla completa (07.3 y 07.3n), con «Ver ajustes» y «Entendido»; se cierra sola al enchufar.
  - Banners de «no llega a la alarma», temperatura, batería baja y carga alta, con las prioridades de 09.2. De noche esperan la batería baja y la carga alta.
  - Bloques junto a la hora: la alarma «En riesgo», el nivel y la temperatura.
- Avisos de batería (08.3): los tres umbrales con − y +, que se guardan al momento.
- Textos en español e inglés y `example/` con cada situación de Penpot.
