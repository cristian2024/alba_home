import 'package:core_battery/core_battery.dart';
import 'package:flutter/services.dart';

import 'battery_channels.dart';
import 'battery_status_mapper.dart';

/// [BatteryReader] sobre `ACTION_BATTERY_CHANGED`. Es una emisión fija de
/// Android: al registrarse llega la última, así que [watchStatus] empieza con
/// la lectura actual.
class AndroidBatteryReader implements BatteryReader {
  const AndroidBatteryReader();

  static const MethodChannel _methods = MethodChannel(BatteryChannels.methods);
  static const EventChannel _events = EventChannel(BatteryChannels.status);

  @override
  Future<BatteryStatus> current() async {
    final Map<Object?, Object?>? raw = await _methods.invokeMapMethod<Object?, Object?>(BatteryChannels.currentMethod);
    return BatteryStatusMapper.fromMap(raw ?? const <Object?, Object?>{});
  }

  @override
  Stream<BatteryStatus> watchStatus() => _events
      .receiveBroadcastStream()
      .map((Object? raw) => BatteryStatusMapper.fromMap(raw! as Map<Object?, Object?>))
      .distinct();
}
