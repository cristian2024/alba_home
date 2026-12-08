import 'dart:async';

import 'package:core_battery/core_battery.dart';
import 'package:core_display/core_display.dart';

/// El modo aparato: sin barras del sistema y, mientras el teléfono está
/// enchufado, con la pantalla siempre encendida. Desenchufado deja que se
/// apague sola, para no vaciar la batería.
///
/// Sin [battery] no puede saber si está enchufado y la mantiene encendida:
/// Alba vive enchufada.
class ApplianceModeService {
  ApplianceModeService({required DisplayControl display, BatteryReader? battery})
      : _display = display,
        _battery = battery;

  final DisplayControl _display;
  final BatteryReader? _battery;
  StreamSubscription<BatteryStatus>? _subscription;
  bool? _keepOn;

  /// Si ahora mantiene la pantalla encendida; `null` antes de [start].
  bool? get keepsScreenOn => _keepOn;

  Future<void> start() async {
    await _display.setImmersive(true);
    final BatteryReader? battery = _battery;
    if (battery == null) {
      await _setKeepOn(true);
      return;
    }
    await _setKeepOn((await battery.current()).isPluggedIn);
    _subscription = battery.watchStatus().listen((BatteryStatus status) => unawaited(_setKeepOn(status.isPluggedIn)));
  }

  Future<void> _setKeepOn(bool keepOn) async {
    if (keepOn == _keepOn) {
      return;
    }
    _keepOn = keepOn;
    await _display.setKeepScreenOn(keepOn);
  }

  /// Deja la pantalla como la tendría cualquier app.
  Future<void> stop() async {
    // Sin esperar: con el reloj simulado de testWidgets no termina.
    unawaited(_subscription?.cancel());
    _subscription = null;
    _keepOn = null;
    await _display.setKeepScreenOn(false);
    await _display.setImmersive(false);
  }
}
