# agenda_domain

Dominio de la agenda, en Dart puro. No sabe nada de pantallas, avisos de Android ni base de datos, así que otra app puede reutilizarlo.

- `AgendaItem`: lo que elige el usuario.
  - `AgendaItem.reminder`: algo que hay que hacer, a una hora.
  - `AgendaItem.event`: algo que ocurre, de una hora a otra (si acaba antes de empezar, es al día siguiente).
  - `AgendaItem.allDay`: un evento de día entero, que avisa a las 9:00.
- `AgendaRepeat`: nunca, cada día, ciertos días de la semana, cada mes o cada año. El día 31 pasa al último día en los meses cortos, y el 29 de febrero, al 28.
- `AgendaOccurrence`: una vez concreta, con sus instantes en UTC.
- `AgendaEntry`: un elemento con lo que ha pasado con él.
  - `pending`: el recordatorio que avisó y no se ha hecho. En una serie, el nuevo sustituye al anterior.
  - `next` y `nextRing`: la próxima vez y el próximo aviso. Un recordatorio sin respuesta avisa una vez más a los 10 minutos.
  - `done` y `snoozed`. En un evento, posponer hasta `startAlertAt` es «Recordar al empezar».
  - `isOver`: ya no queda nada y se puede borrar.
- `AgendaChanges`: cambiar o borrar toda la serie (`all`) o un solo día (`onlyDay`, `withoutDay`). Al mover una serie con algo pendiente, eso queda suelto para que no se pierda.
- `AgendaList`: lo pendiente y lo próximo por días; de cada serie, solo la próxima vez.
- `AgendaRepository`: el contrato de almacenamiento.

La hora actual llega como parámetro y la zona, con un `WallClock`. Qué es «de noche» lo decide quien da los avisos: aquí solo se guarda si algo suena también de noche.

## Copia para otra app

```dart
final String text = AgendaSnapshot.encode(item);
final AgendaItem copy = AgendaSnapshot.decode(text, id: ids.newId());
```

La copia es un JSON corto que cabe en un QR. Conserva `originId` y `revision`, para reconocer que ya se tenía y cuál es más nueva. Si la hizo una versión más nueva, lanza `NewerAgendaSnapshotException`; si no se entiende, `InvalidAgendaSnapshotException`.

## Tests

`package:agenda_domain/testing.dart` trae `agendaRepositoryContract` e `InMemoryAgendaRepository`. `dart test`.
