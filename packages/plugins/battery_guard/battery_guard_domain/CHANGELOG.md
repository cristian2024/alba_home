# Changelog

## 0.1.1 - 2026-12-07

### Corregido

- «No llega a la alarma» avisaba de alarmas de dentro de varios días aunque la batería estuviera llena (al 100 %, una alarma a 124 h con 5 %/h quedaba «en riesgo»). Ahora solo mira las alarmas de las próximas 12 horas (`BatteryThresholds.alarmHorizon`).

### Interno

- README: el plazo de «no llega a la alarma».

## 0.1.0 - 2026-12-05

### Añadido

- `BatteryThresholds`, `BatteryGuard` (cinco avisos, «Entendido» y recordatorio de la crítica) y `DischargeTracker` (consumo aprendido, 5 %/h por defecto).
- `BatteryThresholdsRepository` con `batteryThresholdsRepositoryContract` e `InMemoryBatteryThresholdsRepository`.
