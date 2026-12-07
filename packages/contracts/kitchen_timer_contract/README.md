# kitchen_timer_contract

API pública de los temporizadores de cocina para otros plugins, en Dart puro.

- `ActiveTimersQuery`: `watchActiveTimers()` emite los temporizadores (en marcha, en pausa o terminados sin dar por vistos) al suscribirse y en cada cambio. Cada `ActiveTimer` trae su hora de fin en UTC (o lo que le queda, en pausa): quien lo muestra calcula la cuenta atrás con `remainingAt(now)`.
- Evento `TimerFinished`: un temporizador llegó a su hora de fin.

`package:kitchen_timer_contract/testing.dart`: `activeTimersQueryContract` e `InMemoryActiveTimersQuery`.
