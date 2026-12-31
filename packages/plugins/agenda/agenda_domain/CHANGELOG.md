# Changelog

## 0.1.0 - 2026-12-31

### Añadido

- `AgendaItem`: recordatorios, eventos con horas y eventos de día entero, con `AgendaRepeat` (nunca, cada día, ciertos días, cada mes y cada año) y `AgendaAlert`.
- `AgendaEntry`: lo pendiente, la próxima vez, el próximo aviso, «Hecho» y posponer. `AgendaChanges` cambia o borra un solo día o toda la serie.
- `AgendaList`: lo pendiente y lo próximo, por días.
- `AgendaSnapshot`: la copia con versión para pasar algo a otra app.
- `AgendaRepository` con `agendaRepositoryContract` e `InMemoryAgendaRepository` en `testing.dart`.
