# agenda_isar

Adaptador Isar de la agenda. La app lo elige dentro de `IsarStorage(features: <IsarFeature>[AgendaIsar()])` y el plugin pide `AgendaRepository` sin saber que hay Isar.

Cada recordatorio o evento es una fila de `IsarAgendaEntry`, con sus días saltados, lo hecho y lo pospuesto. Las horas van en minutos desde medianoche y los enumerados, por su nombre. `saveEntries` guarda todo en una transacción. Pasa `agendaRepositoryContract` con Isar real (`setUpAll(initializeIsarForTests)`). El esquema se genera con `melos run gen`.
