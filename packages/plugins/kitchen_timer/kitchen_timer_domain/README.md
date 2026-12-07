# kitchen_timer_domain

Dominio de los temporizadores de cocina, en Dart puro.

- `KitchenTimer`: nombre, duración y, en marcha, la **hora de fin en UTC** (`endsAt`), no el tiempo que queda: si la app se cierra o el teléfono se reinicia, al volver se sabe lo que queda o que ya terminó. En pausa guarda lo que quedaba (`pausedRemaining`). `status(now)` dice si está en marcha, en pausa o terminado (en marcha con la hora de fin pasada); `remaining`, `progress`, `pause`, `resume` y `add` («+1 min»: en marcha retrasa el fin, en pausa suma, terminado vuelve a contar desde ahora).
- `SavedTime`: un tiempo guardado («Pasta · 10 min») con la última vez que se usó; `isNamed` reconoce el nombre sin mayúsculas, `usedFor` lo actualiza al usarlo y `edited` cambia su nombre y su duración.
- `KitchenTimerRepository`: el contrato de almacenamiento. Además de guardar y borrar, recuerda si ya se pusieron los tiempos guardados de fábrica, para no volver a ponerlos si el usuario los borró todos.

Las horas llegan como parámetro: quien lo usa inyecta `Clock` e `IdGenerator` (`core_utils`).

## Tests

`package:kitchen_timer_domain/testing.dart` trae `kitchenTimerRepositoryContract` e `InMemoryKitchenTimerRepository`. `dart test`.
