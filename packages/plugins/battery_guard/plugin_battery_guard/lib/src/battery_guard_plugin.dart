import 'dart:async';

import 'package:alarm_contract/alarm_contract.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import 'battery_guard_dependencies.dart';
import 'domain/battery_guard_service.dart';
import 'i18n/strings.g.dart' as i18n;
import 'presentation/battery_guard_routes.dart';
import 'presentation/common/battery_ambient.dart';
import 'presentation/common/battery_guard_cubit.dart';
import 'presentation/critical/battery_critical_screen.dart';
import 'presentation/settings/battery_settings_screen.dart';

/// Plugin de los avisos de batería.
///
/// Toma del `ServiceLocator` de la app:
/// - `BatteryReader` y `BatteryThresholdsRepository` (obligatorios), que
///   registran los adaptadores que elige la app (`BatteryReaderModule` y
///   `BatteryGuardIsar`).
/// - `NextAlarmQuery` (opcional): la registra la alarma si se inicia antes.
///   Sin ella no hay aviso de «no llega a la alarma».
/// - `Clock` y `WallClock` (opcionales: si faltan usa los suyos).
///
/// Para el reloj es [AmbientStatusSource] (nivel, temperatura y alarma en
/// riesgo) y [AmbientAlertSource] (la crítica a pantalla completa y los
/// banners). Registra en su scope el resumen de Ajustes de los avisos
/// (`SettingsSummaryQuery` con el nombre de [BatteryGuardRoutes.settings]).
class BatteryGuardPlugin extends HomePlugin
    implements AmbientStatusSource, AmbientAlertSource, SettingsSummaryQuery {
  BatteryGuardPlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    Duration? refreshEvery = const Duration(minutes: 1),
  }) : _locator = locator,
       _localization = localization ?? LocalizationCoordinator.instance,
       _refreshEvery = refreshEvery;

  static const String pluginId = 'battery_guard';

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;

  /// Cada cuánto recalcula «no llega a la alarma» con la hora; `null`, nunca
  /// (los tests lo hacen a mano).
  final Duration? _refreshEvery;
  final StreamController<void> _languageChanges =
      StreamController<void>.broadcast();
  StreamSubscription<TimeFormatter>? _timeFormatSubscription;
  Timer? _refreshTimer;

  BatteryGuardDependencies get _dependencies =>
      _locator.get<BatteryGuardDependencies>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'battery.name';

  @override
  String get descriptionKey => 'battery.description';

  @override
  IconData get icon => AppIcons.battery.iconData;

  @override
  String get version => '0.1.5';

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.batteryStrings[key];
        return value is String ? value : null;
      },
      override: (String code, Map<String, Object?> overrides) =>
          i18n.LocaleSettings.instance.overrideTranslationsFromMapSync(
            locale: i18n.AppLocaleUtils.parse(code),
            isFlatMap: false,
            map: overrides,
          ),
    );
  }

  @override
  Future<void> initialize() async {
    registerLocalization();
    await _locator.pushScope(
      pluginId,
      init: (ServiceLocator locator) async {
        final BatteryGuardService service = BatteryGuardService(
          reader: locator.get<BatteryReader>(),
          repository: locator.get<BatteryThresholdsRepository>(),
          clock: locator.isRegistered<Clock>()
              ? locator.get<Clock>()
              : const SystemClock(),
          nextAlarm: locator.isRegistered<NextAlarmQuery>()
              ? locator.get<NextAlarmQuery>()
              : null,
        );
        await service.start();
        locator.registerSingleton<BatteryGuardDependencies>(
          BatteryGuardDependencies(
            service: service,
            wallClock: locator.isRegistered<WallClock>()
                ? locator.get<WallClock>()
                : const SystemWallClock(),
          ),
          dispose: (BatteryGuardDependencies dependencies) =>
              dependencies.service.dispose(),
        );
        locator.registerSingleton<SettingsSummaryQuery>(
          this,
          instanceName: BatteryGuardRoutes.settings,
        );
        _localization.languageCode.addListener(_onLanguageChanged);
        _timeFormatSubscription = TimeFormatCoordinator.instance.changes.listen(
          (TimeFormatter formatter) => _onLanguageChanged(),
        );
        final Duration? every = _refreshEvery;
        if (every != null) {
          _refreshTimer = Timer.periodic(
            every,
            (Timer timer) => service.refresh(),
          );
        }
      },
    );
  }

  void _onLanguageChanged() {
    if (!_languageChanges.isClosed) {
      _languageChanges.add(null);
    }
  }

  @override
  Stream<List<AmbientStatus>> watchStatuses() => _replayMapped(
    (BatteryGuardSnapshot snapshot) =>
        BatteryAmbient.statuses(snapshot, _dependencies.wallClock),
  );

  @override
  Stream<List<AmbientAlert>> watchAlerts() => _replayMapped(
    (BatteryGuardSnapshot snapshot) =>
        BatteryAmbient.alerts(snapshot, _dependencies.wallClock),
  );

  /// Los umbrales en Ajustes. Solo emite cuando cambian, no con cada lectura
  /// de la batería.
  @override
  Stream<SettingsSummary> watchSettingsSummary() => _replayMapped(
    (BatteryGuardSnapshot snapshot) =>
        BatteryAmbient.settingsSummary(snapshot.thresholds),
  ).distinct();

  @override
  Future<void> onAction(String alertId, String actionId) async {
    final BatteryWarningKind? kind = BatteryAmbientIds.kindOf(alertId);
    if (kind != null && actionId == BatteryAmbientIds.acknowledge) {
      _dependencies.service.acknowledge(kind);
    }
  }

  /// Emite lo de ahora al suscribirse y de nuevo con cada cambio de la
  /// batería o del idioma.
  Stream<T> _replayMapped<T>(T Function(BatteryGuardSnapshot snapshot) map) {
    final BatteryGuardService service = _dependencies.service;
    final List<StreamSubscription<Object?>> subscriptions =
        <StreamSubscription<Object?>>[];
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        controller.add(map(service.current));
        subscriptions
          ..add(
            service.changes.listen(
              (BatteryGuardSnapshot snapshot) => controller.add(map(snapshot)),
            ),
          )
          ..add(
            _languageChanges.stream.listen(
              (void _) => controller.add(map(service.current)),
            ),
          );
      },
      onCancel: () {
        for (final StreamSubscription<Object?> subscription in subscriptions) {
          unawaited(subscription.cancel());
        }
        unawaited(controller.close());
      },
    );
    return controller.stream;
  }

  @override
  List<RouteBase> get routes => <RouteBase>[
    GoRoute(
      path: BatteryGuardRoutes.critical,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<BatteryGuardCubit>(
            create: (BuildContext context) =>
                BatteryGuardCubit(_dependencies.service),
            child: BatteryCriticalScreen(
              wallClock: _dependencies.wallClock,
              onOpenSettings: () => context.push(BatteryGuardRoutes.settings),
              onClose: () => _leave(context),
            ),
          ),
    ),
    GoRoute(
      path: BatteryGuardRoutes.settings,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<BatteryGuardCubit>(
            create: (BuildContext context) =>
                BatteryGuardCubit(_dependencies.service),
            child: BatterySettingsScreen(onBack: () => _leave(context)),
          ),
    ),
  ];

  /// Vuelve atrás o, si es la primera pantalla, al inicio de la app.
  static void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Future<void> dispose() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    _localization.languageCode.removeListener(_onLanguageChanged);
    unawaited(_timeFormatSubscription?.cancel());
    _timeFormatSubscription = null;
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}
