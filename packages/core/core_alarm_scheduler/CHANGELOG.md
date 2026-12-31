# Changelog

## 0.2.1 - 2026-12-30

### Interno

- `alarmSchedulerContract` comprueba que la alarma programada conserva su `stopLabel`.

## 0.2.0 - 2026-12-21

### Añadido

- `ScheduledAlarm.stopLabel`: el texto del botón de la notificación que la detiene. `AlarmScheduler` documenta que una alarma puede dejar de sonar sin pasar por la app (ese botón o descartar la notificación): sale de `watchRinging` y quien la programó la da por apagada.

## 0.1.0 - 2026-11-22

### Añadido

- `AlarmScheduler`: programar, cancelar y detener alarmas exactas, ver las pendientes y las que suenan, y consultar o pedir los permisos. `ScheduledAlarm`, `AlarmPermissions` y `AlarmValidation`.
- `package:core_alarm_scheduler/testing.dart`: tests de contrato `alarmSchedulerContract` e `InMemoryAlarmScheduler`, que dispara las alarmas con `fire` o `fireDue`.
