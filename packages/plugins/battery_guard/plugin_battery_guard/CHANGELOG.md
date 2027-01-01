# Changelog

## 0.1.5 - 2027-01-01

### Añadido

- La hora de la alarma en los avisos sigue el formato elegido (`time_format`).

### Corregido

- «la alarma de la 1:30» en lugar de «de las 1:30».

## 0.1.4 - 2026-12-31

### Cambiado

- Prioridades de diez niveles (09.2), con la agenda en el cuarto: todos los avisos menos la batería crítica bajan un nivel. Entre ellos, el orden es el mismo.

## 0.1.3 - 2026-12-08

### Añadido

- Resumen para Ajustes: `BatteryGuardPlugin` es una `SettingsSummaryQuery` (`settings_contract`) y se registra con el nombre de `BatteryGuardRoutes.settings`. Muestra los umbrales de batería baja y carga alta, emite solo cuando cambian y pasa sus tests de contrato.

### Interno

- El ejemplo empieza siempre a la hora de su situación inicial, no a la real: de madrugada, «07.5 · 22 %» no mostraba su aviso y su test fallaba.

## 0.1.2 - 2026-12-07

### Corregido

- «No llega a la alarma» salía con la batería llena por una alarma de dentro de varios días. Ahora solo cuenta la próxima alarma si suena en las próximas 12 horas (`battery_guard_domain` ^0.1.1).
- El bloque del nivel mostraba la batería vacía también al 100 %. Ahora el icono sigue a la carga: una raya por debajo del 34 %, dos hasta el 66 % y tres desde el 67 % (`BatteryLevelIcons`). Los banners de «no llega a la alarma» y de batería baja usan el mismo icono. La crítica sigue con la batería de alerta.
- Tocar la alarma «En riesgo» no hacía nada, y tapa el bloque de la alarma. Ahora abre la lista de alarmas (`AlarmPublicRoutes.alarms` de `alarm_contract` ^0.1.1).

### Interno

- README: el plazo de 12 horas, el icono del nivel y adónde lleva cada bloque.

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
