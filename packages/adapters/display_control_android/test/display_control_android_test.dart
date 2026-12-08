import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';
import 'package:core_display/testing.dart';
import 'package:display_control_android/display_control_android.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plataforma simulada: anota lo que se le pide.
class FakeDisplayBackend implements DisplayBackend {
  final List<String> calls = <String>[];

  @override
  Future<void> setWakelock(bool enabled) async => calls.add('wakelock $enabled');

  @override
  Future<void> setBrightness(double brightness) async => calls.add('brillo $brightness');

  @override
  Future<void> resetBrightness() async => calls.add('brillo del sistema');

  @override
  Future<void> setImmersive(bool immersive) async => calls.add('inmersivo $immersive');
}

void main() {
  displayControlContract('AndroidDisplayControl', create: () => AndroidDisplayControl(backend: FakeDisplayBackend()));

  test('pasa cada ajuste a la plataforma y no la toca con un brillo fuera de rango', () async {
    final FakeDisplayBackend backend = FakeDisplayBackend();
    final AndroidDisplayControl display = AndroidDisplayControl(backend: backend);

    await display.setKeepScreenOn(true);
    await display.setBrightness(0.2);
    await expectLater(display.setBrightness(2), throwsArgumentError);
    await display.resetBrightness();
    await display.setImmersive(true);

    expect(backend.calls, <String>['wakelock true', 'brillo 0.2', 'brillo del sistema', 'inmersivo true']);
  });

  test('el módulo registra el control de pantalla', () async {
    final ServiceLocator services = ServiceLocator();
    await DisplayControlAndroidModule(backend: FakeDisplayBackend()).register(services);

    expect(services.get<DisplayControl>(), isA<AndroidDisplayControl>());
    await services.reset();
  });
}
