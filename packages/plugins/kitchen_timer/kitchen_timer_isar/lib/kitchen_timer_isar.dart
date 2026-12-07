/// Adaptador Isar de los temporizadores de cocina. Quien compone la app solo
/// elige [KitchenTimerIsar]; el plugin pide `KitchenTimerRepository` al
/// `ServiceLocator` sin saber que detrás hay Isar.
library;

export 'src/kitchen_timer_isar.dart';
