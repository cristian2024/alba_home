# Changelog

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
