# kitchen_timer_isar

Adaptador Isar de los temporizadores de cocina. La app lo elige dentro de `IsarStorage(features: <IsarFeature>[KitchenTimerIsar()])` y el plugin pide `KitchenTimerRepository` sin saber que hay Isar.

Guarda los temporizadores (hora de fin en UTC o lo que queda en pausa, en microsegundos) y los tiempos guardados, en transacciones. `IsarKitchenSettings` es una sola fila con lo que no es de un temporizador: si ya se pusieron los tiempos de fábrica. Pasa `kitchenTimerRepositoryContract` con Isar real (`setUpAll(initializeIsarForTests)`). Los esquemas se generan con `melos run gen`.
