import 'dart:async';

import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:display_control_android/display_control_android.dart';
import 'package:flutter/material.dart';
import 'package:plugin_appliance_mode/plugin_appliance_mode.dart';

const BatteryStatus pluggedIn = BatteryStatus(level: 80, state: BatteryChargeState.charging);
const BatteryStatus unplugged = BatteryStatus(level: 80, state: BatteryChargeState.discharging);

/// Ejemplo del modo aparato: la pantalla de verdad y una batería simulada que
/// se enchufa y desenchufa con un botón, para ver que la pantalla se queda
/// encendida o se apaga sola.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ExampleWorld world = ExampleWorld();
  await world.start();
  runApp(ApplianceModeExampleApp(world: world));
}

/// Lo que el ejemplo compone. [display] es la pantalla de verdad salvo que
/// el test dé otra.
class ExampleWorld {
  ExampleWorld({DisplayControl? display}) : _display = display;

  final DisplayControl? _display;
  final ServiceLocator locator = ServiceLocator();
  final InMemoryBatteryReader battery = InMemoryBatteryReader(initial: pluggedIn);
  late final ApplianceModePlugin plugin = ApplianceModePlugin(locator: locator);

  DisplayControl get display => locator.get<DisplayControl>();

  Future<void> start() async {
    final DisplayControl? display = _display;
    if (display == null) {
      await const DisplayControlAndroidModule().register(locator);
    } else {
      locator.registerSingleton<DisplayControl>(display);
    }
    locator.registerSingleton<BatteryReader>(battery);
    await plugin.initialize();
  }
}

class ApplianceModeExampleApp extends StatelessWidget {
  const ApplianceModeExampleApp({super.key, required this.world});

  final ExampleWorld world;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Modo aparato',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
        supportedLocales: LocalizationCoordinator.supportedLocales,
        builder: (BuildContext context, Widget? child) => AppViewport(child: child ?? const SizedBox.shrink()),
        home: _ExampleScreen(world: world),
      );
}

class _ExampleScreen extends StatefulWidget {
  const _ExampleScreen({required this.world});

  final ExampleWorld world;

  @override
  State<_ExampleScreen> createState() => _ExampleScreenState();
}

class _ExampleScreenState extends State<_ExampleScreen> {
  bool _plugged = true;
  DisplayState _state = const DisplayState();

  ExampleWorld get _world => widget.world;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    // Deja que el plugin reciba la lectura antes de mirar la pantalla.
    await Future<void>.delayed(Duration.zero);
    final DisplayState state = await _world.display.current();
    if (mounted) {
      setState(() => _state = state);
    }
  }

  void _toggle() {
    setState(() => _plugged = !_plugged);
    _world.battery.set(_plugged ? pluggedIn : unplugged);
    unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle bodyStyle = AppTypography.bodyLarge.copyWith(color: theme.textPrimary);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s400,
          children: <Widget>[
            Text(_plugged ? 'Enchufado' : 'Desenchufado', style: AppTypography.title.copyWith(color: theme.textPrimary)),
            Text(_state.keepScreenOn ? 'La pantalla no se apaga' : 'La pantalla se apaga sola', style: bodyStyle),
            Text(_state.immersive ? 'Sin barras del sistema' : 'Con barras del sistema', style: bodyStyle),
            AppButton(
              label: _plugged ? 'Desenchufar' : 'Enchufar',
              icon: AppIcons.plug,
              size: AppButtonSize.standard,
              onPressed: _toggle,
            ),
          ],
        ),
      ),
    );
  }
}
