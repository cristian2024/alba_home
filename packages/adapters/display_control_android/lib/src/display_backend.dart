import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Lo que [AndroidDisplayControl] pide a la plataforma, detrás de una
/// interfaz para probar el adaptador sin aparato.
abstract interface class DisplayBackend {
  /// Mantiene la pantalla encendida o deja que se apague.
  Future<void> setWakelock(bool enabled);

  /// Brillo de la app, de 0 a 1.
  Future<void> setBrightness(double brightness);

  /// Vuelve al brillo del sistema.
  Future<void> resetBrightness();

  /// Oculta las barras del sistema (vuelven un momento al deslizar desde el
  /// borde) o las muestra.
  Future<void> setImmersive(bool immersive);
}

/// [DisplayBackend] sobre `wakelock_plus`, `screen_brightness` y
/// `SystemChrome`.
class PluginDisplayBackend implements DisplayBackend {
  const PluginDisplayBackend();

  @override
  Future<void> setWakelock(bool enabled) => WakelockPlus.toggle(enable: enabled);

  @override
  Future<void> setBrightness(double brightness) =>
      ScreenBrightness.instance.setApplicationScreenBrightness(brightness);

  @override
  Future<void> resetBrightness() => ScreenBrightness.instance.resetApplicationScreenBrightness();

  @override
  Future<void> setImmersive(bool immersive) =>
      SystemChrome.setEnabledSystemUIMode(immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
}
