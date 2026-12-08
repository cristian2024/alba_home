import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';
import 'package:core_display/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_appliance_mode/plugin_appliance_mode.dart';

const BatteryStatus plugged = BatteryStatus(level: 80, state: BatteryChargeState.charging);
const BatteryStatus unplugged = BatteryStatus(level: 80, state: BatteryChargeState.discharging);

/// Deja pasar los eventos ya encolados.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('ApplianceModeService', () {
    test('al empezar oculta las barras y, enchufado, mantiene la pantalla encendida', () async {
      final InMemoryDisplayControl display = InMemoryDisplayControl();
      final InMemoryBatteryReader battery = InMemoryBatteryReader(initial: plugged);
      final ApplianceModeService service = ApplianceModeService(display: display, battery: battery);

      expect(service.keepsScreenOn, isNull);
      await service.start();

      expect(display.state, const DisplayState(keepScreenOn: true, immersive: true));
      expect(service.keepsScreenOn, isTrue);
      await service.stop();
      await battery.close();
    });

    test('al desenchufar deja que se apague y al enchufar la vuelve a encender', () async {
      final InMemoryDisplayControl display = InMemoryDisplayControl();
      final InMemoryBatteryReader battery = InMemoryBatteryReader(initial: unplugged);
      final ApplianceModeService service = ApplianceModeService(display: display, battery: battery);
      await service.start();
      expect(display.state.keepScreenOn, isFalse);

      battery.set(plugged);
      await settle();
      expect(display.state.keepScreenOn, isTrue);

      battery.set(const BatteryStatus(level: 100, state: BatteryChargeState.full));
      await settle();
      expect(display.state.keepScreenOn, isTrue);

      battery.set(unplugged);
      await settle();
      expect(display.state.keepScreenOn, isFalse);
      await service.stop();
      await battery.close();
    });

    test('sin batería que leer, la mantiene encendida', () async {
      final InMemoryDisplayControl display = InMemoryDisplayControl();
      final ApplianceModeService service = ApplianceModeService(display: display);

      await service.start();

      expect(display.state, const DisplayState(keepScreenOn: true, immersive: true));
      await service.stop();
    });

    test('al parar deja la pantalla como cualquier app y no sigue la batería', () async {
      final InMemoryDisplayControl display = InMemoryDisplayControl();
      final InMemoryBatteryReader battery = InMemoryBatteryReader(initial: plugged);
      final ApplianceModeService service = ApplianceModeService(display: display, battery: battery);
      await service.start();

      await service.stop();
      battery.set(const BatteryStatus(level: 90, state: BatteryChargeState.charging));
      await settle();

      expect(display.state, const DisplayState());
      expect(service.keepsScreenOn, isNull);
      await battery.close();
    });
  });

  group('ApplianceModePlugin', () {
    test('se describe, no tiene pantallas y arranca y para el modo aparato', () async {
      final ServiceLocator locator = ServiceLocator();
      final InMemoryDisplayControl display = InMemoryDisplayControl();
      final InMemoryBatteryReader battery = InMemoryBatteryReader(initial: plugged);
      final LocalizationCoordinator localization = LocalizationCoordinator();
      locator
        ..registerSingleton<DisplayControl>(display)
        ..registerSingleton<BatteryReader>(battery);
      final ApplianceModePlugin plugin = ApplianceModePlugin(locator: locator, localization: localization);

      expect(plugin.id, 'appliance_mode');
      expect(plugin.version, '0.1.0');
      expect(plugin.icon, AppIcons.plug.iconData);
      expect(plugin.routes, isEmpty);
      expect(await plugin.isAvailable(), isTrue);

      await plugin.initialize();
      expect(plugin.service, isNotNull);
      expect(display.state, const DisplayState(keepScreenOn: true, immersive: true));
      expect(localization.translate(plugin.nameKey), 'Modo aparato');
      expect(localization.translate(plugin.descriptionKey), contains('enchufado'));

      await plugin.dispose();
      expect(plugin.service, isNull);
      expect(display.state, const DisplayState());
      await plugin.dispose();
      await locator.reset();
      await battery.close();
    });

    test('sin BatteryReader la pantalla queda siempre encendida; sin localización usa la de siempre', () async {
      final ServiceLocator locator = ServiceLocator()..registerSingleton<DisplayControl>(InMemoryDisplayControl());
      final ApplianceModePlugin plugin = ApplianceModePlugin(locator: locator);

      await plugin.initialize();

      expect(plugin.service!.keepsScreenOn, isTrue);
      expect(LocalizationCoordinator.instance.translate('appliance.name'), 'Modo aparato');
      await plugin.dispose();
      await locator.reset();
    });

    test('las traducciones se pueden sustituir', () async {
      final ServiceLocator locator = ServiceLocator()..registerSingleton<DisplayControl>(InMemoryDisplayControl());
      final LocalizationCoordinator localization = LocalizationCoordinator();
      final ApplianceModePlugin plugin = ApplianceModePlugin(locator: locator, localization: localization);
      await plugin.initialize();

      localization.setLanguage('es');
      localization.overrideTranslations('appliance_mode', 'es', <String, Object?>{
        'appliance': <String, Object?>{'name': 'Aparato'},
      });

      expect(localization.translate(plugin.nameKey), 'Aparato');
      localization.overrideTranslations('appliance_mode', 'es', <String, Object?>{});
      await plugin.dispose();
      await locator.reset();
    });
  });
}
