import 'package:core_di/core_di.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:storage_isar/adapter.dart';

import 'isar_kitchen_timer_repository.dart';
import 'models/isar_kitchen_settings.dart';
import 'models/isar_kitchen_timer.dart';
import 'models/isar_saved_time.dart';

/// Adaptador Isar de los temporizadores de cocina. Quien compone la app solo
/// lo elige, dentro de `IsarStorage(features: <IsarFeature>[KitchenTimerIsar()])`;
/// con la base abierta registra `KitchenTimerRepository` en el
/// `ServiceLocator`.
class KitchenTimerIsar implements IsarFeature {
  const KitchenTimerIsar();

  @override
  List<CollectionSchema<dynamic>> get schemas => const <CollectionSchema<dynamic>>[
        IsarKitchenTimerSchema,
        IsarSavedTimeSchema,
        IsarKitchenSettingsSchema,
      ];

  @override
  void register(ServiceLocator services, Isar isar) =>
      services.registerSingleton<KitchenTimerRepository>(IsarKitchenTimerRepository(isar));
}
