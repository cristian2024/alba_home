# battery_guard_domain

Dominio de los avisos de batería, en Dart puro.

- `BatteryThresholds`: los umbrales de 08.3 (batería baja 20 %, carga alta 80 %, temperatura 42 °C, con sus rangos y pasos) y los fijos: crítica al 5 %, recordatorio al 3 % y `alarmHorizon`, las 12 horas en las que se mira la próxima alarma.
- `BatteryGuard.evaluate`: los avisos activos por prioridad (09.2) con sus datos: crítica, no llega a la alarma, temperatura, baja y carga alta. `acknowledge` («Entendido») oculta el banner o la pantalla hasta que el aviso deja de cumplirse; la crítica aceptada vuelve al 3 %.
- `DischargeTracker`: aprende cuánto baja la batería por hora sin cargador (con media hora y dos puntos de bajada) y, hasta tener datos, supone 5 % por hora. Con él se estima si se llega a la próxima alarma por encima del 5 %, solo si suena dentro de `alarmHorizon` (la noche que viene).
- `BatteryThresholdsRepository`, con `batteryThresholdsRepositoryContract` e `InMemoryBatteryThresholdsRepository` en `testing.dart`.
