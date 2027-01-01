# time_format_domain

Dominio del formato de hora de Alba, en Dart puro.

- `TimeFormatRepository`: dónde se guarda el formato elegido en Ajustes (11.1). El adaptador lo elige la app (`time_format_shared_preferences`).

Cómo se escribe una hora está en `time_format`, que usan todos los plugins.

`package:time_format_domain/testing.dart`: `timeFormatRepositoryContract`, que toda implementación debe pasar, e `InMemoryTimeFormatRepository`.

## Tests

`dart test`.
