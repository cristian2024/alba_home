import 'dart:async';

import 'package:core_battery/core_battery.dart';
import 'package:flutter/services.dart';

import 'battery_channels.dart';
import 'battery_status_mapper.dart';

/// [BatteryReader] sobre `ACTION_BATTERY_CHANGED`. Es una emisión fija de
/// Android: al registrarse llega la última, así que [watchStatus] empieza con
/// la lectura actual.
///
/// Un `EventChannel` solo tiene un oyente en Android: cada
/// `receiveBroadcastStream()` nuevo deja sin cambios al anterior. Por eso
/// todos los [watchStatus] comparten una sola suscripción ([_shared]) y cada
/// uno empieza con [current].
class AndroidBatteryReader implements BatteryReader {
  const AndroidBatteryReader();

  static const MethodChannel _methods = MethodChannel(BatteryChannels.methods);
  static const EventChannel _events = EventChannel(BatteryChannels.status);

  /// La única suscripción a Android, compartida. Se abre con el primer oyente
  /// y se cierra con el último.
  static final Stream<BatteryStatus> _shared = _events
      .receiveBroadcastStream()
      .map((Object? raw) => BatteryStatusMapper.fromMap(raw! as Map<Object?, Object?>));

  @override
  Future<BatteryStatus> current() async {
    final Map<Object?, Object?>? raw = await _methods.invokeMapMethod<Object?, Object?>(BatteryChannels.currentMethod);
    return BatteryStatusMapper.fromMap(raw ?? const <Object?, Object?>{});
  }

  @override
  Stream<BatteryStatus> watchStatus() {
    StreamSubscription<BatteryStatus>? subscription;
    late final StreamController<BatteryStatus> controller;
    controller = StreamController<BatteryStatus>(
      onListen: () {
        subscription = _shared.listen(controller.add, onError: controller.addError);
        // Los oyentes que llegan después del primero no reciben la emisión
        // fija: empiezan con la lectura actual.
        unawaited(
          current().then(
            (BatteryStatus status) => controller.isClosed ? null : controller.add(status),
            onError: (Object error, StackTrace stack) => controller.isClosed ? null : controller.addError(error, stack),
          ),
        );
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría.
      onCancel: () {
        unawaited(subscription?.cancel());
        unawaited(controller.close());
      },
    );
    return controller.stream.distinct();
  }
}
