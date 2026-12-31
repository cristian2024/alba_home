# plugin_battery_guard

Plugin de los avisos de batería de Alba. No tiene pantalla de modo: publica avisos y bloques para el reloj y tiene dos pantallas propias.

## Composición

La app registra en el `ServiceLocator`:
- `BatteryReader` (de `core_battery`), con `BatteryReaderModule` de `battery_reader_android`;
- `BatteryThresholdsRepository`, con `BatteryGuardIsar`;
- opcionalmente `Clock`, `WallClock` (de `wall_clock`) y `NextAlarmQuery` (de `alarm_contract`). La registra la alarma en su `initialize()`, así que la batería va después de la alarma. Sin ella no hay aviso de «no llega a la alarma».

Después crea `BatteryGuardPlugin(locator: …)`, llama a `initialize()` y añade `plugin.routes` a su `GoRouter`.

## Qué publica

Las reglas son las de `battery_guard_domain`. El plugin recalcula con cada lectura de la batería, con cada cambio de umbrales o de la próxima alarma, y cada minuto (el tiempo que falta para la alarma cambia).

| Aviso | Prioridad | Forma | De noche | Bloques |
| :--- | :--- | :--- | :--- | :--- |
| Crítica (≤ 5 % sin cargador) | 3 | Pantalla completa, ruta `/battery/critical` | Se muestra | «5 % · Batería», urgente |
| No llega a la alarma (próximas 12 h) | 5 | Banner | Se muestra | «6:30 · En riesgo» y «22 % · Batería» |
| Temperatura | 6 | Banner | Se muestra | «43 °C · Teléfono» |
| Batería baja | 7 | Banner | Espera a la mañana | «18 % · Batería» |
| Carga alta | 8 | Banner con «Hecho» | Espera a la mañana | — |

- **«Entendido» o «Hecho»** quita el banner (o la pantalla) hasta que el aviso deja de cumplirse. El bloque sigue mientras dure. La crítica vuelve al 3 %.
- **«No llega a la alarma»** pone sus dos bloques con la misma prioridad, para que tapen el bloque normal de la alarma, como en 07.5.
- **«No llega a la alarma»** solo mira la próxima alarma si suena en las próximas 12 horas: una de dentro de días no está en riesgo aunque el consumo supuesto lo diga.
- La alarma «En riesgo» abre la lista de alarmas (`AlarmPublicRoutes.alarms` de `alarm_contract`), igual que el bloque de la alarma al que tapa. Los bloques del nivel y de la temperatura abren los avisos de batería.
- El icono del nivel, y el de los banners de «no llega a la alarma» y batería baja, sigue a la carga: una raya por debajo del 34 %, dos hasta el 66 % y tres desde el 67 %; la crítica lleva la batería de alerta.

- **Ajustes**: registra una `SettingsSummaryQuery` (`settings_contract`) con el nombre de `BatteryGuardRoutes.settings`, el resumen de su fila en el índice: «Baja al 20 %, alta al 80 %». Solo emite cuando cambian los umbrales.

## Pantallas

| Ruta | Pantallas | Qué es |
| :--- | :--- | :--- |
| `/battery/critical` | 07.3, 07.3n | Batería crítica: la alarma que no sonará (o que el teléfono se apaga) y el recordatorio al 3 %. «Ver ajustes» abre los avisos; se cierra al aceptarla o al enchufar (si los avisos están encima, al volver a ella) |
| `/battery/settings` | 08.3 | Batería baja (10–40 %, de 5 en 5), carga alta (60–95 %, de 5 en 5) y temperatura (38–50 °C, de 1 en 1). Cada paso se guarda al momento |

Textos en español e inglés con slang. `example/` lleva la batería en memoria, con un botón por cada pantalla de Penpot y la vista previa del banner y los bloques que ganarían.
