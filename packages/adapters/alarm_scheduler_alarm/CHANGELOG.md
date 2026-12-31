# Changelog

## 0.2.1 - 2026-12-30

### Cambiado

- Con la app a la vista, la notificación de lo que suena pasa a un canal discreto (`ForegroundAlarmNotification`, nativo): sin aviso flotante encima de la pantalla de la alarma. Vuelve a avisar, con su botón, si otra app pasa delante o se bloquea el teléfono.

## 0.2.0 - 2026-12-21

### Añadido

- `core_alarm_scheduler` ^0.2.0: `ScheduledAlarm.stopLabel` es el botón «Detener» de la notificación de `alarm` (`stopButton`) y viaja en el payload. Con botón, deslizar la notificación no la apaga (`androidStopAlarmOnDismiss: false`): vuelve a salir mientras suene. Sin botón, deslizarla la detiene, como antes.

## 0.1.1 - 2026-11-23

### Corregido

- Los sonidos de otros paquetes (`packages/<paquete>/assets/…`) no sonaban: `alarm` los buscaba como archivo y la alarma quedaba muda. Ahora `AppDocumentsSoundFiles` copia el asset a los documentos de la app antes de programar y `alarm` reproduce esa copia.
- Si el sonido no se puede preparar, suena el tono de alarma del sistema en lugar de nada.

### Añadido

- `AlarmSoundFiles` y `AlarmSchedulerModule(soundFiles:)` para elegir dónde quedan los sonidos.

## 0.1.0 - 2026-11-22

### Añadido

- `AlarmSchedulerModule`: `AlarmScheduler` sobre el paquete `alarm` 5.15.0 y `permission_handler`, que pasa `alarmSchedulerContract`.
