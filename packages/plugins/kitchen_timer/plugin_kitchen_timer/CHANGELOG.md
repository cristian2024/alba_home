# Changelog

## 0.2.3 - 2027-01-01

### Añadido

- La hora a la que terminó un temporizador sigue el formato elegido (`time_format`). Las duraciones no cambian.

### Corregido

- «terminó a la 1:30» en lugar de «a las 1:30».

## 0.2.2 - 2026-12-31

### Cambiado

- Prioridades de diez niveles (09.2): los bloques de un temporizador en marcha y en pausa pasan al 10 y al 12. Terminado sigue en el 2.

## 0.2.1 - 2026-12-31

### Cambiado

- «Ver todos» destaca entre los tiempos guardados: borde y texto ámbar y una flecha (`KitchenShowAllChip`), sin el lavado ámbar de la ficha elegida. Ya no escribe cuántos hay (el lector de pantalla sí lo dice), así que en 05.3 cabe junto a tres tiempos en el Huawei.

## 0.2.0 - 2026-12-21

### Añadido

- «Tiempos guardados» (`/kitchen/saved`): todos los tiempos guardados, del más reciente al más antiguo, con scroll vertical. Se abre con la ficha «Ver todos», que sale al final de las fichas de 05.1 y 05.3 cuando alguna no cabe en las dos filas. Tocar uno empieza a contar (desde 05.1) o lo elige (desde 05.3); mantenerlo pulsado lo edita. No está en Penpot.
- `KitchenChipRows.more`: la ficha que sale al final de la última fila solo si alguna se queda fuera.
- La notificación del temporizador lleva el botón «Detener» (`ScheduledAlarm.stopLabel`, de `core_alarm_scheduler` ^0.2.0). Si uno terminado deja de sonar desde ahí, `KitchenTimerService` lo quita como «Detener».

## 0.1.1 - 2026-12-07

### Añadido

- «Editar tiempo» (`/kitchen/saved/:id`): al mantener pulsada una ficha de tiempo guardado, en 05.1 o en 05.3, se cambian su nombre y su duración o se borra. Renombrarlo como otro deja solo el editado.
- Los tiempos de fábrica no vuelven si se borraron todos.

### Corregido

- 05.4: en horizontal el teclado tapaba el campo. Mientras está abierto, el campo sube a la cabecera en lugar del título y las sugerencias se ocultan.

## 0.1.0 - 2026-12-07

### Añadido

- `KitchenTimerPlugin`: varios temporizadores a la vez para el modo cocina.
  - La cocina (05.1, 05.2 y 05.2b): tiempos guardados de un toque, la cuenta atrás en grande o en tarjetas, pausa, seguir, «+1 min» y detener con «Deshacer».
  - Nuevo temporizador (05.3) con ruedas y tiempos guardados, y su nombre (05.4) con sugerencias.
  - Terminados (05.5 y 05.6) a pantalla completa, también de noche.
  - Una alarma de `core_alarm_scheduler` por temporizador, para que suene aunque la app muera, y sonido de reserva con `core_audio`.
  - Bloques para el reloj y aviso a pantalla completa con prioridad 2; `ActiveTimersQuery` y `TimerFinished`.
  - Cabe en el espacio útil del teléfono: respeta la barra de estado, deja libres los puntos de los modos y, si falta sitio, recorta huecos antes que fichas o botones.
- Textos en español e inglés y `example/` con cada situación de Penpot.
