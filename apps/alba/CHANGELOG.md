# Changelog

## 0.14.0+15 - 2027-01-01

### Añadido

- Formato de hora (`plugin_time_format` 0.1.0): en Ajustes se elige entre 24 horas, como hasta ahora, y 12 horas con «a. m.» y «p. m.». Cambia al momento en el reloj, las alarmas, la agenda, el horario de noche y los avisos.
- Al eliminar una alarma se puede deshacer durante 5 segundos.

### Cambiado

- El índice de Ajustes tiene ocho secciones.

### Corregido

- Las frases dicen «a la 1:30» en lugar de «a las 1:30».

## 0.13.0+14 - 2026-12-31

### Añadido

- Agenda (`plugin_agenda` 0.1.0): recordatorios y eventos que se repiten y avisan aunque Alba esté cerrada. Es un modo, a la derecha de Cocina, y también se abre desde Ajustes. En el reloj salen lo pendiente y lo próximo de hoy.
- Sus avisos esperan callados mientras haya otro más importante a pantalla completa: la alarma, un temporizador terminado o la batería crítica.

### Cambiado

- El índice de Ajustes tiene siete secciones y se desliza.
- Los avisos siguen los diez niveles de prioridad de 09.2, con la agenda en el cuarto.
- Tests de integración: uno nuevo para los recordatorios, y los toques esperan a que la página deje de deslizarse.

## 0.12.1+13 - 2026-12-31

### Cambiado

- Cocina: la ficha «Ver todos» destaca en ámbar entre los tiempos guardados (`plugin_kitchen_timer` 0.2.1).

## 0.12.0+12 - 2026-12-31

### Añadido

- Tests que comprueban que la app define todos los textos de sus paquetes, en español e inglés, y que son los que se ven.

### Cambiado

- La app es la dueña de los textos: están todos en `assets/i18n/<paquete>/<idioma>.json` y se inyectan al arrancar. Los de los paquetes quedan como contrato y respaldo. No cambia ningún texto de las pantallas.
- El nombre del aviso silencioso en los ajustes de Android también es de la app: «Alarma con Alba abierta».

## 0.11.0+11 - 2026-12-30

### Añadido

- Icono de Alba en lugar del de Flutter: adaptable, con capa de un color para los iconos temáticos de Android 13 o posterior, y PNG para Android 7.
- Ambientes `produccion` (`com.uranodev.alba`) y `pruebas` (`com.uranodev.alba.pruebas`, «Alba (pruebas)», el que se usa sin `--flavor`). Conviven en el teléfono, cada uno con sus datos.
- Tests de integración en el teléfono (`integration_test/`), con los adaptadores de verdad: arranque, alarmas guardadas y programadas tras reabrir la app, alarma que suena, se pospone y se apaga, y temporizador de cocina.

### Cambiado

- `alarm_scheduler_alarm` ^0.2.1: con Alba delante, la alarma y los temporizadores ya no sacan un aviso flotante encima de su pantalla.
- `plugin_alarm` ^0.2.1: con la alarma sonando solo responden sus botones; tocar la hora ya no la pospone.

### Corregido

- `plugin_alarm` ^0.2.1: la alarma pospuesta vuelve a sonar aunque haya otra activa más temprana. Antes se apagaba.

## 0.10.0+10 - 2026-12-08

### Añadido

- Tras un minuto sin tocar la pantalla se vuelve al reloj (`IdleReturn`), salvo con un aviso a pantalla completa delante.
- Ajustes completo: la guía de Huawei (`HuaweiGuidePlugin`), Horario de noche, Avisos de batería e Idioma (`LanguagePlugin`) junto a Alarmas y Fotos, con el resumen de cada sección bajo su título.
- Adaptadores `LanguageSharedPreferences`, `HuaweiGuideSharedPreferences` y `HuaweiGuideAndroidModule`.
- Firma de release desde `android/key.properties`.

### Cambiado

- El identificador pasa de `com.example.alba` a `com.uranodev.alba`, el definitivo. Instalarla así crea otra app: la de `com.example.alba` se desinstala a mano.
- El idioma elegido en Ajustes manda sobre el del sistema.
- `plugin_kitchen_timer` ^0.2.0: «Ver todos» los tiempos guardados y «Detener» en la notificación.
- `plugin_alarm` ^0.2.0, `alarm_scheduler_alarm` ^0.2.0 y `core_alarm_scheduler` ^0.2.0: «Apagar» en la notificación de la alarma, para pararla aunque otra app esté delante.

### Corregido

- Con Alba en segundo plano, la alarma podía sonar sin botón para apagarla: el botón de inicio (y el gesto atrás) quitaba su pantalla y `AmbientAlertNavigator` no la volvía a abrir. Ahora un aviso a pantalla completa vuelve delante mientras siga activo.

## 0.9.0+9 - 2026-12-08

### Añadido

- Modo aparato: `DisplayControlAndroidModule` y `ApplianceModePlugin`, que ocultan las barras del sistema y mantienen la pantalla encendida mientras el teléfono está enchufado.
- Alba puede ser la pantalla de inicio (`HOME` y `DEFAULT`). El botón de inicio vuelve al reloj desde cualquier pantalla.

### Cambiado

- `launchMode` pasa a `singleTask`, como en cualquier pantalla de inicio.
- `battery_reader_android` ^0.1.1: el modo aparato y los avisos de batería escuchan la batería a la vez.

## 0.8.0+8 - 2026-12-07

### Añadido

- Composición de las fotos: `PhotoSourceLocalFolderModule` (la carpeta `Alba/Fotos`), `PhotoFrameSharedPreferences` y `PhotoFramePlugin`, que se inicia antes que el reloj para darle la foto de fondo. «Abrir carpeta» abre `Alba/Fotos` en el gestor de archivos.
- Ajustes (08.1) con `SettingsPlugin`: por ahora, Alarmas y Fotos.
- Permisos de almacenamiento y `requestLegacyExternalStorage` en el manifiesto.

### Cambiado

- Mantener la hora abre Ajustes en lugar de la lista de alarmas.
- El inicio es el de `albaModes` (el reloj), no el primer plugin con pantalla.

## 0.7.0+7 - 2026-12-07

### Añadido

- Composición de la cocina: `KitchenTimerIsar` en `IsarStorage` y `KitchenTimerPlugin`. Cocina es el modo a la derecha del reloj; sus bloques cambian a Cocina y un temporizador terminado sale a pantalla completa.

### Cambiado

- `plugin_alarm` ^0.1.4: la sincronización de alarmas ya no cancela los temporizadores de cocina.
- `plugin_battery_guard` ^0.1.2: «En riesgo» solo para la alarma de la noche que viene, icono según la carga y el bloque lleva a Alarmas.

## 0.6.0+6 - 2026-12-07

### Añadido

- Composición de los sonidos: `AmbientSoundsSharedPreferences` y `AmbientSoundsPlugin`.
- Deslizar entre modos (09.1) con la página siguiendo al dedo: hacia la derecha del reloj está Sonidos. Los puntos de modo se ven siempre, tenues, y del todo al deslizar. El gesto atrás de Android vuelve de Sonidos al reloj y el bloque de un sonido cambia a Sonidos.

## 0.5.0+5 - 2026-12-05

### Añadido

- Composición de la batería: `BatteryGuardIsar` en `IsarStorage`, `BatteryReaderModule` (lector de Android) y `BatteryGuardPlugin`, que va después de la alarma para encontrar la próxima alarma.

## 0.4.0+4 - 2026-12-02

### Añadido

- `AppViewport` en toda la app: se ajusta al espacio útil de la pantalla (en el Mate 20 Lite, unos 750 × 330 dp frente a los 891 × 411 del diseño).
- `AudioPlaybackModule` (`just_audio`): la alarma deja escuchar los sonidos al elegirlos.

## 0.3.0+3 - 2026-11-26

### Añadido

- Composición del reloj: `ClockIsar` y `ClockPlugin`, que pasa a ser el inicio.
- `AmbientHost` junta también los bloques de estado, aplica las horas de silencio de noche y es el `AmbientFeed` del reloj; se crea antes que los plugins.
- De noche, toda la app en negro y ámbar (`AppToneScope` y `AppTheme.night`).
- `bootstrapAlba(clock:)` para fijar la hora en los tests.

### Cambiado

- Mantener la hora abre la lista de alarmas mientras no haya ajustes.

## 0.2.0+2 - 2026-11-23

### Añadido

- Composición de la alarma: `IsarStorage` con `AlarmIsar`, `AlarmSchedulerModule` y `AlarmPlugin`, con su ciclo de vida.
- `AmbientHost` y `AmbientAlertNavigator`: el aviso a pantalla completa que gana (la alarma sonando) abre su pantalla esté donde esté la app.
- Tema claro y oscuro de `design_system`, idioma del sistema y cambio de idioma en las páginas abiertas.
- Mientras no exista el reloj, el inicio lleva a la lista de alarmas.

### Cambiado

- `compileSdk` 37, que exige `permission_handler`.

## 0.1.0+1 - 2026-11-22

### Añadido

- App inicial: arranca en horizontal, prepara el `ServiceLocator` de `core_di` y muestra el nombre sobre negro.
- Android con `minSdk` 24 y etiqueta «Alba».
