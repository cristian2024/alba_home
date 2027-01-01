# time_format_shared_preferences

Adaptador del formato de hora elegido en Ajustes (11.1) sobre shared_preferences.

- `SharedPreferencesTimeFormatRepository`: implementa `TimeFormatRepository` de `time_format_domain` con la clave `timeFormat.format`. Pasa sus tests de contrato. Un valor que no conoce cuenta como no haber elegido.
- `TimeFormatSharedPreferences`: el `DependencyModule` que la app pone en su lista de adaptadores.

## Tests

`flutter test`, con shared_preferences en memoria.
