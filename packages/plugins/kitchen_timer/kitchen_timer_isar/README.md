# kitchen_timer_isar

Adaptador Isar de los temporizadores de cocina. La app lo elige dentro de `IsarStorage(features: <IsarFeature>[KitchenTimerIsar()])` y el plugin pide `KitchenTimerRepository` sin saber que hay Isar.

Guarda los temporizadores (hora de fin en UTC o lo que queda en pausa, en microsegundos) y los tiempos guardados, en transacciones. Pasa `kitchenTimerRepositoryContract` con Isar real (`setUpAll(initializeIsarForTests)`). Los esquemas se generan con `melos run gen`.
