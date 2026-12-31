# plugin_clock

Plugin del reloj de Alba: la pantalla principal.

## Composición

La app registra en el `ServiceLocator`:
- `NightScheduleRepository`, con `ClockIsar`;
- opcionalmente `Clock`, `WallClock` (de `wall_clock`), `CurrentPhotoQuery` (las fotos) y un `AmbientFeed` (los bloques y avisos de todos los plugins, que implementa la app).

Después crea `ClockPlugin(locator: …, settingsRoute: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. Mantener la hora 2 s abre `settingsRoute`. Tocar un bloque abre su ruta con `push`, o con `openRoute` si la app lo pasa (Alba cambia de modo con `go`).

## Qué publica

- `NightModeQuery` (de `clock_contract`): la fase de noche según el horario. La app la usa para el tono de noche y las horas de silencio de los avisos.
- `NightHoursQuery` (de `clock_contract`): el horario de noche, para saber si una hora futura caerá de noche.
- `SettingsSummaryQuery` (de `settings_contract`), con el nombre de `ClockRoutes.nightSchedule`: el resumen de la fila de Ajustes, «De 22:30 a 6:45».
- `AmbientStatusSource`: el bloque «22:30 · Modo noche» en los 30 min anteriores a la noche.

## Pantallas

| Ruta | Pantallas | Qué es |
| :--- | :--- | :--- |
| `/clock` | 02.1 a 02.9 | El reloj: foto con su degradado (o fondo liso sin fotos), fecha, hora, hasta dos bloques (los normales a la izquierda y los de aviso a la derecha, salvo los de `byPrioritySources`; el nombre puede ocupar dos líneas) y el banner que gane. Se funde a negro antes de la noche (y vuelve después) y va en negro y ámbar de noche. Sin fotos, durante el fundido el texto pasa a claro cuando el que peor se lee del tema (también la fecha y los bloques) baja de 4,5:1 y el claro se lee mejor (`ClockTone`); Penpot solo lo dibuja con foto (02.4). Mantener la hora abre ajustes, con un halo que con bloques se estrecha para no tocarlos; un toque corto muestra la pista |
| `/clock/night-schedule` | 08.2 | Horario de noche, con ruedas; se guarda al girar |

El degradado sobre la foto sigue el 72 % del diseño y sube si una foto lo pidiera para que la hora se lea a 7:1 (`PhotoScrim` de `clock_domain`, con la luminancia de la mitad inferior de la foto).

Textos en español e inglés con slang. `example/` lleva el reloj en memoria con botones para saltar a la hora de cada pantalla.
