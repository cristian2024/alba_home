# battery_guard_isar

Adaptador Isar de los avisos de batería. La app lo elige dentro de `IsarStorage(features: <IsarFeature>[BatteryGuardIsar()])` y el plugin pide `BatteryThresholdsRepository` sin saber que hay Isar.

Guarda los umbrales en una sola fila; sin fila, da los de por defecto (20 %, 80 %, 42 °C). Pasa `batteryThresholdsRepositoryContract` con Isar real. El esquema se genera con `melos run gen`.
