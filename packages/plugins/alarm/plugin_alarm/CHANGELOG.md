# Changelog

## 0.2.3 - 2027-01-01

### Añadido

- Las horas siguen el formato elegido (`time_format`): con 12 horas, «6:30 a. m.» en la lista, al sonar, en los bloques y en la notificación, que se vuelve a programar al cambiarlo. Al editar, selector «a. m. / p. m.» bajo la hora.
- Al eliminar una alarma, su fila queda 5 segundos con «Deshacer», que la devuelve tal como estaba, también si estaba pospuesta. Antes se borraba sin vuelta atrás.

### Corregido

- «a la 1:30» en lugar de «a las 1:30».

## 0.2.2 - 2026-12-31

### Cambiado

- Prioridades de diez niveles (09.2), con la agenda en el cuarto: las alarmas sin permiso pasan al 5 y el bloque de la próxima alarma, al 11.

## 0.2.1 - 2026-12-30

### Cambiado

- Con la alarma sonando solo responden «Mantén para apagar» y «Posponer». Antes, tocar la hora o cualquier otro sitio la posponía (así estaba en Penpot) y parecía que se había apagado. La pista de abajo dice cuántas veces se puede posponer.

### Corregido

- Posponer apagaba la alarma si había otra activa con una hora más temprana: al reprogramar esa otra, `alarm` repite lo que suena, y se tomaba por un timbrazo nuevo que borraba la posposición. No volvía a sonar.
- Al posponerla o apagarla, la pantalla se vaciaba de golpe y se veía cerrarse una pantalla en blanco. Ahora conserva su contenido hasta cerrarse, también la de la alarma pospuesta.

## 0.2.0 - 2026-12-21

### Añadido

- La notificación de la alarma lleva el botón «Apagar» (`ScheduledAlarm.stopLabel`, de `core_alarm_scheduler` ^0.2.0), para apagarla aunque Alba no esté delante.
- Resumen para Ajustes: `AlarmPlugin` es una `SettingsSummaryQuery` (`settings_contract`) y se registra con el nombre de `AlarmRoutes.base`. Dice cuántas alarmas hay activas y a qué hora suena la próxima, y pasa sus tests de contrato.

### Corregido

- Si la alarma dejaba de sonar sin pasar por la app (el botón de la notificación, o deslizarla), la pantalla de la alarma seguía abierta en silencio. Ahora `HandleRingStopped` la apaga como en la app: cierra la sesión, desactiva las de una sola vez y programa la próxima. Posponer o apagar en la app no la apaga otra vez: `DismissAlarm` cierra la sesión antes de detenerla.

## 0.1.5 - 2026-12-07

### Cambiado

- La ruta de la lista (`AlarmRoutes.base`, `/alarm`) sale de `AlarmPublicRoutes.alarms` de `alarm_contract`, para que otros plugins la abran sin importar este. Necesita `alarm_contract` ^0.1.1.

### Interno

- README: la ruta de la lista es pública.

## 0.1.4 - 2026-12-07

### Corregido

- Al sincronizar se cancelaba todo lo programado que no fuera una alarma, también las alarmas de otros plugins que comparten el `AlarmScheduler` (los temporizadores de cocina). Ahora solo cancela ids sin espacio de nombres: los de otros plugins (`kitchen_timer:…`) se quedan.

## 0.1.3 - 2026-12-02

### Añadido

- Al elegir un sonido, suena una vez para saber cuál es, y se calla al cerrar el diálogo. Necesita que la app registre `AudioPlayback` (`core_audio`); sin él, no suena.

### Cambiado

- «Nueva» y «Guardar» son botones de 48, como en Penpot: en el teléfono los de 72 se veían demasiado gordos.
- El nombre se escribe en un diálogo de una sola fila (campo y «Listo»): con el teclado abierto en horizontal queda muy poco alto.

### Corregido

- La lista vacía, la edición y la repetición se desplazan si no caben, y los diálogos también: en pantallas bajas el contenido quedaba cortado.

## 0.1.2 - 2026-11-26

### Corregido

Diferencias con Penpot encontradas al comparar las pantallas a 891 × 411 en claro, oscuro y noche:

- La cabecera mide 72 aunque no haya botón de volver (03.1, 03.3). «Nueva» y «Guardar» siguen en 72, como decidió el proyecto frente a los 48 de Penpot.
- La lista vacía no repite «Nueva» en la cabecera, y «Nueva alarma» es grande (03.2).
- Con las alarmas bloqueadas, la cabecera no anuncia la próxima: no sonará (03.7).
- «Descartar» lleva la X, y el aviso de descartar cambios ya no subraya sus textos (03.3b).
- La pista «Toca en cualquier sitio para posponer» usa `type.label`; mientras se mantiene para apagar, deja sitio a la barra y el botón no se oscurece (03.5, 03.5b).
- Requiere `design_system` 0.1.2: de noche, «Apagar alarma» va rellena (03.6bn).

## 0.1.1 - 2026-11-23

### Corregido

- Una alarma de una sola vez que sonaba con la app cerrada seguía activa y pasaba al día siguiente. Ahora `SyncAlarmSchedule` guarda el instante para el que la programa y, si al arrancar ya pasó, la desactiva, como al apagarla.
- Al arrancar porque una alarma está sonando, la sincronización ya no la reprograma (eso la cortaba): espera a que `HandleAlarmRang` abra su sesión.

## 0.1.0 - 2026-11-22

### Añadido

- `AlarmPlugin`: lista, edición, días, descartar cambios, alarma sonando con «mantén para apagar» y pospuesta (pantallas 03.1 a 03.8), en español e inglés y con TalkBack.
- Casos de uso: crear, editar, borrar, activar, sincronizar con Android, sonar, posponer y apagar.
- `NextAlarmQuery`, cápsulas (`AmbientStatusSource`) y avisos (`AmbientAlertSource`) para el reloj; eventos `AlarmRang`, `AlarmSnoozed` y `AlarmDismissed`.
- Tres sonidos propios generados con `tool/generate_sounds.py`.
- App de ejemplo con todo en memoria.
