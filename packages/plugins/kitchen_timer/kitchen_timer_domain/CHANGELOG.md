# Changelog

## 0.1.1 - 2026-12-07

### Añadido

- `KitchenTimerRepository.deleteSavedTime`, y `savedTimesSeeded` y `markSavedTimesSeeded` para no volver a poner los tiempos de fábrica si el usuario los borró todos. Con sus tests de contrato.
- `SavedTime.edited`: otro nombre y otra duración sin cambiar de sitio.

## 0.1.0 - 2026-12-07

### Añadido

- `KitchenTimer` con la hora de fin en UTC, pausa, seguir, «+1 min» y terminado; `SavedTime` para los tiempos guardados.
- `KitchenTimerRepository` con `kitchenTimerRepositoryContract` e `InMemoryKitchenTimerRepository` en `testing.dart`.
