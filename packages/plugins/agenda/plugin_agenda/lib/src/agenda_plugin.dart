import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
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

import 'agenda_dependencies.dart';
import 'domain/agenda_board.dart';
import 'domain/agenda_editor.dart';
import 'domain/agenda_service.dart';
import 'i18n/strings.g.dart' as i18n;
import 'presentation/agenda_routes.dart';
import 'presentation/alert/agenda_alert_screen.dart';
import 'presentation/common/agenda_ambient.dart';
import 'presentation/common/agenda_board_cubit.dart';
import 'presentation/common/agenda_format.dart';
import 'presentation/edit/agenda_edit_cubit.dart';
import 'presentation/edit/agenda_edit_screen.dart';
import 'presentation/list/agenda_list_screen.dart';

/// Plugin de agenda: recordatorios y eventos.
///
/// Toma del `ServiceLocator` de la app:
/// - `AgendaRepository` y `AlarmScheduler` (obligatorios), que registran los
///   adaptadores que elige la app. Con el `AlarmScheduler` avisa aunque la app
///   muera.
/// - `NightHoursQuery` (opcional): el horario de noche, en el que no suena. Lo
///   registra el reloj, que debe inicializarse antes.
/// - `Clock`, `IdGenerator` y `WallClock` (opcionales: si faltan usa los
///   suyos).
///
/// Registra en su scope el resumen para Ajustes (`SettingsSummaryQuery`, con el
/// nombre de [AgendaRoutes.base]). Para el reloj es [AmbientStatusSource] (lo
/// pendiente y lo próximo de hoy) y [AmbientAlertSource] (los avisos).
class AgendaPlugin extends HomePlugin
    implements HomePluginEntryRoute, AmbientStatusSource, AmbientAlertSource {
  /// Con [holdAlerts] en `true`, los avisos esperan sin sonar: para un aviso
  /// más importante que no suena, como la batería crítica. La alarma y los
  /// temporizadores se detectan solos.
  AgendaPlugin({
    required ServiceLocator locator,
    LocalizationCoordinator? localization,
    Stream<bool>? holdAlerts,
    Duration? tickEvery = const Duration(seconds: 1),
  }) : _locator = locator,
       _localization = localization ?? LocalizationCoordinator.instance,
       _holdAlerts = holdAlerts,
       _tickEvery = tickEvery;

  static const String pluginId = 'agenda';

  /// Prioridad de sus avisos (09.2): lo que vaya por delante los hace esperar.
  static const int alertPriority = AgendaPriorities.alert;

  final ServiceLocator _locator;
  final LocalizationCoordinator _localization;
  final Stream<bool>? _holdAlerts;

  /// Cada cuánto mira la hora; `null`, nunca (los tests lo hacen a mano).
  final Duration? _tickEvery;
  final StreamController<void> _languageChanges =
      StreamController<void>.broadcast();
  StreamSubscription<TimeFormatter>? _timeFormatSubscription;
  StreamSubscription<bool>? _holdSubscription;
  Timer? _ticker;

  AgendaDependencies get _dependencies => _locator.get<AgendaDependencies>();

  @override
  String get id => pluginId;

  @override
  String get nameKey => 'agenda.name';

  @override
  String get descriptionKey => 'agenda.description';

  @override
  IconData get icon => AppIcons.calendar.iconData;

  @override
  String get version => '0.1.1';

  @override
  String get entryRoute => AgendaRoutes.base;

  @override
  Future<bool> isAvailable() async => true;

  /// Registra el idioma y las traducciones del plugin. Es idempotente.
  void registerLocalization() {
    _localization.register(
      pluginId,
      (String code) => i18n.LocaleSettings.setLocaleRawSync(code),
      translate: (String key) {
        final Object? value = i18n.agendaStrings[key];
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
        final AgendaRepository repository = locator.get<AgendaRepository>();
        final Clock clock = locator.isRegistered<Clock>()
            ? locator.get<Clock>()
            : const SystemClock();
        final IdGenerator ids = locator.isRegistered<IdGenerator>()
            ? locator.get<IdGenerator>()
            : const UuidV4Generator();
        final WallClock wallClock = locator.isRegistered<WallClock>()
            ? locator.get<WallClock>()
            : const SystemWallClock();
        final AgendaService service = AgendaService(
          repository: repository,
          scheduler: locator.get<AlarmScheduler>(),
          clock: clock,
          wallClock: wallClock,
          nightHours: locator.isRegistered<NightHoursQuery>()
              ? locator.get<NightHoursQuery>()
              : null,
          texts: (AgendaOccurrence occurrence, DateTime at) {
            final i18n.AgendaTranslations$agenda$alertView$es alertStrings =
                i18n.agendaStrings.agenda.alertView;
            return (
              title: occurrence.item.name,
              body: AgendaFormat.alertMessage(
                occurrence,
                now: at,
                wallClock: wallClock,
              ),
              stop: occurrence.item.isReminder
                  ? alertStrings.notificationDone
                  : alertStrings.notificationOk,
            );
          },
        );
        await service.start();
        locator
          ..registerSingleton<AgendaDependencies>(
            AgendaDependencies(
              service: service,
              editor: AgendaEditor(repository, ids, clock, wallClock),
              clock: clock,
              wallClock: wallClock,
            ),
            dispose: (AgendaDependencies dependencies) =>
                dependencies.service.dispose(),
          )
          ..registerSingleton<SettingsSummaryQuery>(
            _AgendaSettingsSummary(this),
            instanceName: AgendaRoutes.base,
          );
        _localization.languageCode.addListener(_onLanguageChanged);
        _timeFormatSubscription = TimeFormatCoordinator.instance.changes.listen(
          (TimeFormatter formatter) => _onLanguageChanged(),
        );
        _holdSubscription = _holdAlerts?.listen(service.setHeld);
        final Duration? every = _tickEvery;
        if (every != null) {
          _ticker = Timer.periodic(every, (Timer timer) => service.tick());
        }
      },
    );
  }

  void _onLanguageChanged() {
    if (!_languageChanges.isClosed) {
      _languageChanges.add(null);
    }
    unawaited(_dependencies.service.refreshTexts());
  }

  @override
  Stream<List<AmbientStatus>> watchStatuses() => _replayMapped(
    (AgendaBoard board) =>
        AgendaAmbient.statuses(board, _dependencies.wallClock),
  );

  @override
  Stream<List<AmbientAlert>> watchAlerts() => _replayMapped(
    (AgendaBoard board) => AgendaAmbient.alerts(
      board,
      _dependencies.wallClock,
      _dependencies.clock.nowUtc(),
    ),
  );

  @override
  Future<void> onAction(String alertId, String actionId) async {
    final AgendaService service = _dependencies.service;
    final List<OpenAlert> open = service.current.visibleAlerts;
    if (alertId == AgendaAmbientIds.alert &&
        actionId == AgendaAmbientIds.respond &&
        open.isNotEmpty) {
      await service.respond(open.first);
    }
  }

  /// Lo de ahora al suscribirse y de nuevo con cada cambio de la agenda o del
  /// idioma.
  Stream<T> _replayMapped<T>(T Function(AgendaBoard board) map) {
    final AgendaService service = _dependencies.service;
    final List<StreamSubscription<Object?>> subscriptions =
        <StreamSubscription<Object?>>[];
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        controller.add(map(service.current));
        subscriptions
          ..add(
            service.changes.listen(
              (AgendaBoard board) => controller.add(map(board)),
            ),
          )
          ..add(
            _languageChanges.stream.listen(
              (void _) => controller.add(map(service.current)),
            ),
          );
      },
      onCancel: () {
        // Sin esperarlas: con el reloj simulado de testWidgets no terminan.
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
      path: AgendaRoutes.base,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AgendaBoardCubit>(
            create: (BuildContext context) => AgendaBoardCubit(_dependencies),
            child: AgendaListScreen(
              onCreate: () => context.push(AgendaRoutes.create),
              onOpen: (String id, DateTime day) =>
                  context.push(AgendaRoutes.editOf(id, day)),
            ),
          ),
    ),
    GoRoute(
      path: AgendaRoutes.create,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AgendaEditCubit>(
            create: (BuildContext context) => AgendaEditCubit(_dependencies),
            child: AgendaEditScreen(
              wallClock: _dependencies.wallClock,
              onDone: () => _leave(context),
            ),
          ),
    ),
    GoRoute(
      path: AgendaRoutes.edit,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AgendaEditCubit>(
            create: (BuildContext context) => AgendaEditCubit(
              _dependencies,
              itemId: state.pathParameters['id'] ?? '',
              day: AgendaRoutes.dayOf(state.pathParameters),
            ),
            child: AgendaEditScreen(
              wallClock: _dependencies.wallClock,
              onDone: () => _leave(context),
            ),
          ),
    ),
    GoRoute(
      path: AgendaRoutes.alert,
      builder: (BuildContext context, GoRouterState state) =>
          BlocProvider<AgendaBoardCubit>(
            create: (BuildContext context) => AgendaBoardCubit(_dependencies),
            child: AgendaAlertScreen(onClose: () => _leave(context)),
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
    _ticker?.cancel();
    _ticker = null;
    unawaited(_holdSubscription?.cancel());
    _holdSubscription = null;
    _localization.languageCode.removeListener(_onLanguageChanged);
    unawaited(_timeFormatSubscription?.cancel());
    _timeFormatSubscription = null;
    if (_locator.hasScope(pluginId)) {
      await _locator.dropScope(pluginId);
    }
  }
}

/// El resumen de la agenda en el índice de Ajustes: «1 pendiente».
class _AgendaSettingsSummary implements SettingsSummaryQuery {
  const _AgendaSettingsSummary(this._plugin);

  final AgendaPlugin _plugin;

  @override
  Stream<SettingsSummary> watchSettingsSummary() => _plugin._replayMapped(
    (AgendaBoard board) => SettingsSummary(
      AgendaFormat.settingsSummary(board, _plugin._dependencies.wallClock),
    ),
  );
}
