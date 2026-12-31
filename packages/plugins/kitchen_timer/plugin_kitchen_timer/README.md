# plugin_kitchen_timer

Plugin de cocina de Alba: varios temporizadores a la vez, con nombre y tiempos guardados. Es un modo (la pantalla `/kitchen`, a la derecha del reloj), publica bloques para el reloj y avisa a pantalla completa cuando uno termina.

## Composición

La app registra en el `ServiceLocator`:
- `KitchenTimerRepository`, con `KitchenTimerIsar` de `kitchen_timer_isar`;
- `AlarmScheduler` (de `core_alarm_scheduler`), con `AlarmSchedulerModule`. Programa una alarma por temporizador en marcha, así que suena aunque la app muera. Su notificación lleva «Detener», y detenerlo ahí lo quita como desde la pantalla;
- opcionalmente `AudioPlayback` (de `core_audio`): con la app abierta, suena por él si Android no deja programar alarmas exactas;
- opcionalmente `Clock`, `IdGenerator`, `WallClock` (de `wall_clock`) y `EventBus` (de `core_events`).

Después crea `KitchenTimerPlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. La primera vez pone los tiempos guardados de 05.1 (pasta, huevo pasado, arroz y té); si el usuario los borra todos, no vuelven.

## Qué publica

- **`ActiveTimersQuery`** (de `kitchen_timer_contract`) en su scope: los temporizadores en marcha y en pausa.
- **`TimerFinished`** por el `EventBus`, una vez por temporizador terminado.
- **Bloques** para el reloj, uno por temporizador, que abren la cocina:

  | Estado | Prioridad | Bloque |
  | :--- | :--- | :--- |
  | Terminado | 2 | «0:00 · Pasta», aviso |
  | En marcha | 10 | «8:24 · Pasta» |
  | En pausa | 12 | «3:10 · Huevos» |

- **Aviso a pantalla completa** con prioridad 2 y ruta `/kitchen/finished` mientras haya terminados. Acciones `add_minute`, `stop` (el primero) y `stop_all`.

Las alarmas que programa llevan el prefijo `kitchen_timer:` y solo toca las suyas.

## Pantallas

| Ruta | Pantallas | Qué es |
| :--- | :--- | :--- |
| `/kitchen` | 05.1, 05.2, 05.2b | Sin temporizadores, los tiempos guardados de un toque. Con uno, la cuenta atrás en grande; con varios, tarjetas (hasta tres centradas, con más se deslizan). Al detener una tarjeta queda 5 s con «Deshacer». Si alguno terminó, enseña los terminados |
| `/kitchen/new` | 05.3 | Minutos (0–99) y segundos con ruedas, el nombre y los tiempos guardados. Empieza con el más reciente |
| `/kitchen/new/name` | 05.4 | El nombre, el único sitio con teclado, con sugerencias. En horizontal el teclado tapa casi todo: mientras está abierto, el campo va en la cabecera y las sugerencias se ocultan |
| `/kitchen/saved` | 05.7 | «Tiempos guardados»: todos, con scroll vertical. Se abre con la ficha «Ver todos» (borde y texto ámbar, con flecha) de 05.1 y 05.3, que sale solo si alguno no cabe en las dos filas. Tocar uno empieza a contar (desde 05.1) o lo elige (desde 05.3) y devuelve su id con `pop`; mantenerlo pulsado lo edita |
| `/kitchen/saved/:id` | Editar tiempo | Se abre manteniendo pulsada una ficha de tiempo guardado (en 05.1 o 05.3). Ruedas y nombre como 05.3, «Guardar» y «Borrar». No está en Penpot |
| `/kitchen/finished` | 05.5, 05.6 | Uno terminado a pantalla completa («Añadir 1 min» y «Detener») o varios en tarjetas con ✓ y «Parar los dos» o «Parar todos». Se cierra sola cuando no queda ninguno, si está delante |

«Pasta lista», «Huevos listos»: la concordancia sale del nombre (termina en -a, femenino; en -s, plural).

Textos en español e inglés con slang. `example/` lleva todo en memoria con el reloj de verdad, un botón por cada pantalla de Penpot y la vista previa de los bloques.
