# battery_reader_android

Adaptador de `core_battery` para Android. La app elige `BatteryReaderModule`, que registra `BatteryReader`.

## Cómo funciona

- **Origen:** un poco de Kotlin escucha `ACTION_BATTERY_CHANGED`, una emisión fija de Android que no necesita permisos. Al registrarse llega la última lectura, así que `watchStatus` empieza siempre con la actual.
- **Lectura:** el nivel va en porcentaje (`level * 100 / scale`) y la temperatura en grados (Android la da en décimas).
- **Estado de carga:** manda el cargador. Hay teléfonos que informan «sin cargar» estando desenchufados, o «llena» después de quitar el cable. Por eso, sin cargador la lectura es siempre `discharging`, y con cargador puede ser `charging`, `full` o `notCharging`.
- **Repetidas:** Android emite también cuando cambia el voltaje. `watchStatus` descarta las lecturas iguales seguidas.
- **Varios oyentes:** un `EventChannel` tiene un solo oyente en Android, así que todos los `watchStatus` comparten una suscripción. Cada uno empieza con la lectura actual.

## Tests

La parte de Kotlin se simula sobre los canales (`MethodChannel` y `EventChannel`), y con ella el adaptador pasa el contrato completo. La prueba real se hace en el teléfono.
