# plugin_agenda

Plugin de agenda de Alba: recordatorios (algo que hay que hacer, queda pendiente hasta marcarlo) y eventos (algo que ocurre y pasa solo). Es un modo (la pantalla `/agenda`), publica bloques para el reloj y avisa a pantalla completa. Las reglas están en `agenda_domain`.

## Composición

La app registra en el `ServiceLocator`:
- `AgendaRepository`, con `AgendaIsar` de `agenda_isar`;
- `AlarmScheduler` (de `core_alarm_scheduler`). Programa el próximo aviso de cada cosa, así que suena aunque la app muera. El botón de su notificación vale por «Hecho» o «Entendido»;
- opcionalmente `NightHoursQuery` (de `clock_contract`): el horario en el que los avisos salen sin sonar. Quien lo registre se inicializa antes que la agenda. Sin él, suenan siempre;
- opcionalmente `Clock`, `IdGenerator` y `WallClock` (de `wall_clock`).

Después crea `AgendaPlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`. Con `holdAlerts` en `true`, los avisos esperan callados: es para un aviso más importante que no suena, como la batería crítica. Si suena la alarma o un temporizador, esperan solos.

## Qué publica

- **`SettingsSummaryQuery`** con el nombre `/agenda`: «1 pendiente», «2 para hoy · próximo a las 15:00».
- **Bloques** para el reloj, que abren la agenda:

  | Estado | Prioridad | Bloque |
  | :--- | :--- | :--- |
  | Pendiente | 4 | «9:00 · Regar las plantas»; con varios, «2 · Pendientes» |
  | Lo próximo de hoy | 13 | «15:00 · Cita médica»; de día entero, «Hoy · Cumpleaños» |

  De noche solo sale lo que toca esa noche.
- **Aviso a pantalla completa** con prioridad 4 y ruta `/agenda/alert`.

Las alarmas que programa llevan el prefijo `agenda:` y solo toca las suyas.

## Pantallas

| Ruta | Pantallas | Qué es |
| :--- | :--- | :--- |
| `/agenda` | 10.1, 10.1b, 10.2 | Lo que quedó sin hacer y lo que viene, por días |
| `/agenda/new` | 10.3 a 10.8 | Crear. Guardar sin nombre lo pide |
| `/agenda/edit/:id/:day` | 10.3 a 10.9 | Editar o borrar la vez de un día (`AgendaRoutes.editOf`) |
| `/agenda/alert` | 10.10, 10.11 | El aviso y posponer. Se cierra sola cuando no queda ninguno |

Un aviso dura un minuto. Un recordatorio sin respuesta avisa otra vez a los 10 minutos y después queda pendiente.

El sonido lo genera `tool/generate_sounds.py`. Textos en español e inglés con slang. `example/` lleva todo en memoria con el reloj de verdad, un botón por situación y la vista previa de los bloques; no suena.
