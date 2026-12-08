import 'package:core_display/core_display.dart';

import 'display_backend.dart';

/// [DisplayControl] del aparato. Pasa `displayControlContract`.
///
/// La app es la única que toca estos ajustes mientras está delante, así que
/// el estado es el último que se pidió: la plataforma no siempre deja leerlo
/// (el modo inmersivo, por ejemplo).
class AndroidDisplayControl implements DisplayControl {
  AndroidDisplayControl({DisplayBackend backend = const PluginDisplayBackend()}) : _backend = backend;

  final DisplayBackend _backend;
  DisplayState _state = const DisplayState();

  @override
  Future<DisplayState> current() async => _state;

  @override
  Future<void> setKeepScreenOn(bool keepOn) async {
    await _backend.setWakelock(keepOn);
    _state = DisplayState(keepScreenOn: keepOn, brightness: _state.brightness, immersive: _state.immersive);
  }

  @override
  Future<void> setBrightness(double brightness) async {
    DisplayValidation.brightness(brightness);
    await _backend.setBrightness(brightness);
    _state = DisplayState(keepScreenOn: _state.keepScreenOn, brightness: brightness, immersive: _state.immersive);
  }

  @override
  Future<void> resetBrightness() async {
    await _backend.resetBrightness();
    _state = DisplayState(keepScreenOn: _state.keepScreenOn, immersive: _state.immersive);
  }

  @override
  Future<void> setImmersive(bool immersive) async {
    await _backend.setImmersive(immersive);
    _state = DisplayState(keepScreenOn: _state.keepScreenOn, brightness: _state.brightness, immersive: immersive);
  }
}
