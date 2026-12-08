# Changelog

## 0.1.1 - 2026-12-08

### Corregido

- `watchStatus` con varios oyentes: solo el último recibía los cambios, porque un `EventChannel` tiene un solo oyente en Android. Ahora todos comparten una suscripción y cada uno empieza con la lectura actual.

## 0.1.0 - 2026-12-05

### Añadido

- `BatteryReaderModule`: `BatteryReader` sobre `ACTION_BATTERY_CHANGED` de Android (nivel, estado de carga y temperatura), sin permisos, que pasa `batteryReaderContract`.
