import 'package:agenda_domain/agenda_domain.dart';
import 'package:agenda_domain/testing.dart';
import 'package:alarm_domain/alarm_domain.dart';
import 'package:alarm_domain/testing.dart';
import 'package:alba/src/alba_app.dart';
import 'package:alba/src/alba_bootstrap.dart';
import 'package:alba/src/alba_composition.dart';
import 'package:alba/src/ambient/ambient_host.dart';
import 'package:alba/src/i18n/injected_translations.dart';
import 'package:alba/src/navigation/mode_pager.dart';
import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:ambient_sounds_domain/testing.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:clock_domain/clock_domain.dart';
import 'package:clock_domain/testing.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_audio/testing.dart';
import 'package:core_battery/core_battery.dart';
import 'package:core_battery/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_contracts/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:core_display/core_display.dart';
import 'package:core_display/testing.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:huawei_guide_domain/testing.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:kitchen_timer_domain/testing.dart';
import 'package:language_domain/language_domain.dart';
import 'package:language_domain/testing.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:plugin_agenda/plugin_agenda.dart';
import 'package:plugin_alarm/plugin_alarm.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';
import 'package:plugin_appliance_mode/plugin_appliance_mode.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_clock/plugin_clock.dart';
import 'package:plugin_huawei_guide/plugin_huawei_guide.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_language/plugin_language.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';
import 'package:plugin_settings/plugin_settings.dart';
import 'package:plugin_time_format/plugin_time_format.dart';
import 'package:time_format/time_format.dart';
import 'package:time_format_domain/testing.dart';
import 'package:time_format_domain/time_format_domain.dart';

import 'helpers/app_translations.dart';
import 'helpers/marked_asset_bundle.dart';
import 'helpers/test_gestures.dart';

/// Los adaptadores en memoria, en lugar de Isar, del paquete `alarm`, de
/// `just_audio`, de shared_preferences, del lector de batería de Android y de
/// la carpeta de las fotos y de los ajustes de EMUI.
class _InMemoryAdapters implements DependencyModule {
  _InMemoryAdapters(Clock clock)
    : scheduler = InMemoryAlarmScheduler(clock: clock);

  final InMemoryAlarmRepository repository = InMemoryAlarmRepository();
  final InMemoryAlarmScheduler scheduler;
  final InMemoryNightScheduleRepository schedule =
      InMemoryNightScheduleRepository();
  final InMemoryBatteryReader battery = InMemoryBatteryReader(
    initial: const BatteryStatus(
      level: 64,
      state: BatteryChargeState.discharging,
      temperatureCelsius: 30,
    ),
  );
  final InMemoryBatteryThresholdsRepository thresholds =
      InMemoryBatteryThresholdsRepository();
  final InMemoryAudioPlayback playback = InMemoryAudioPlayback();
  final InMemorySoundPreferencesRepository sounds =
      InMemorySoundPreferencesRepository();
  final InMemoryKitchenTimerRepository kitchen =
      InMemoryKitchenTimerRepository();
  final InMemoryAgendaRepository agenda = InMemoryAgendaRepository();
  final InMemoryPhotoSource photos = InMemoryPhotoSource();
  final InMemoryDisplayControl display = InMemoryDisplayControl();
  final InMemoryLanguagePreferenceRepository language =
      InMemoryLanguagePreferenceRepository();
  final InMemoryTimeFormatRepository timeFormat =
      InMemoryTimeFormatRepository();
  final InMemoryHuaweiGuideRepository huaweiGuide =
      InMemoryHuaweiGuideRepository();
  final InMemoryAppLaunchSettings appLaunch = InMemoryAppLaunchSettings();

  @override
  Future<void> register(ServiceLocator services) async => services
    ..registerSingleton<PluginPreferenceRepository>(
      InMemoryPluginPreferenceRepository(),
    )
    ..registerSingleton<AlarmRepository>(repository)
    ..registerSingleton<AlarmScheduler>(scheduler)
    ..registerSingleton<NightScheduleRepository>(schedule)
    ..registerSingleton<BatteryReader>(battery)
    ..registerSingleton<BatteryThresholdsRepository>(thresholds)
    ..registerFactory<AudioPlayback>(() => playback)
    ..registerSingleton<SoundPreferencesRepository>(sounds)
    ..registerSingleton<KitchenTimerRepository>(kitchen)
    ..registerSingleton<AgendaRepository>(agenda)
    ..registerSingleton<PhotoSource>(photos)
    ..registerSingleton<DisplayControl>(display)
    ..registerSingleton<LanguagePreferenceRepository>(language)
    ..registerSingleton<TimeFormatRepository>(timeFormat)
    ..registerSingleton<HuaweiGuideRepository>(huaweiGuide)
    ..registerSingleton<AppLaunchSettings>(appLaunch)
    ..registerSingleton<PhotoFrameRepository>(InMemoryPhotoFrameRepository());
}

/// La alarma de verdad, sin el refresco periódico (en testWidgets queda un
/// temporizador pendiente).
HomePlugin _alarm(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AlarmPlugin(
  locator: locator,
  localization: localization,
  refreshEvery: null,
);

/// El reloj de verdad, sin refresco ni tick periódicos.
HomePlugin _clock(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => ClockPlugin(
  locator: locator,
  localization: localization,
  settingsRoute: SettingsRoutes.base,
  refreshEvery: null,
  tick: null,
  openRoute: openAlbaRoute,
  byPrioritySources: const <String>{AgendaPlugin.pluginId},
);

/// La batería de verdad, sin el refresco periódico.
HomePlugin _batteryGuard(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => BatteryGuardPlugin(
  locator: locator,
  localization: localization,
  refreshEvery: null,
);

/// Los sonidos de verdad, sin el tick periódico.
HomePlugin _ambientSounds(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AmbientSoundsPlugin(
  locator: locator,
  localization: localization,
  tickEvery: null,
);

/// La cocina de verdad, sin el tick periódico.
HomePlugin _kitchenTimer(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => KitchenTimerPlugin(
  locator: locator,
  localization: localization,
  tickEvery: null,
);

/// La agenda de verdad, sin el tick periódico.
HomePlugin _agenda(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => AgendaPlugin(
  locator: locator,
  localization: localization,
  holdAlerts: locator.get<AmbientHost>().watchFullScreenAbove(
    AgendaPlugin.alertPriority,
  ),
  tickEvery: null,
);

/// El modo aparato de verdad.
HomePlugin _applianceMode(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => ApplianceModePlugin(locator: locator, localization: localization);

/// Las fotos de verdad, sin el tick periódico.
HomePlugin _photoFrame(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => PhotoFramePlugin(
  locator: locator,
  localization: localization,
  tickEvery: null,
);

/// El idioma de verdad.
HomePlugin _language(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => LanguagePlugin(locator: locator, localization: localization);

/// El formato de hora de verdad.
HomePlugin _timeFormat(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => TimeFormatPlugin(locator: locator, localization: localization);

/// La guía de Huawei de verdad.
HomePlugin _huaweiGuide(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => HuaweiGuidePlugin(locator: locator, localization: localization);

/// Los ajustes de verdad, con las secciones de la app y sus resúmenes.
HomePlugin _settings(
  ServiceLocator locator,
  LocalizationCoordinator localization,
) => SettingsPlugin(
  links: albaSettingsLinks,
  locator: locator,
  localization: localization,
  openRoute: openAlbaRoute,
);

/// Un plugin que falla al iniciar no impide arrancar a los demás.
class _BrokenPlugin extends HomePlugin {
  @override
  String get id => 'broken';
  @override
  String get nameKey => id;
  @override
  String get descriptionKey => id;
  @override
  IconData get icon => AppIcons.x.iconData;
  @override
  String get version => '0.0.0';
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> initialize() => Future<void>.error(StateError('roto'));
  @override
  List<RouteBase> get routes => const <RouteBase>[];
  @override
  Future<void> dispose() async {}
}

/// Un recordatorio del 18 de noviembre de 2026 a las [hour].
AgendaItem _reminder(int hour) => AgendaItem.reminder(
  id: 'basura',
  name: 'Sacar la basura',
  firstDay: DateTime.utc(2026, 11, 18),
  time: AgendaTime(hour, 0),
);

/// Lo que el test pone en la carpeta de fotos antes de arrancar.
void Function(InMemoryPhotoSource photos)? adaptersPhotos;

void main() {
  late _InMemoryAdapters adapters;
  late AlbaEnvironment environment;

  /// [hour]:[minute] del 18 de noviembre de 2026 en la zona de la máquina.
  DateTime localTime(int hour, int minute) =>
      DateTime(2026, 11, 18, hour, minute).toUtc();

  Future<void> start(
    WidgetTester tester, {
    List<Alarm> alarms = const <Alarm>[],
    List<KitchenTimer> timers = const <KitchenTimer>[],
    List<AgendaItem> agenda = const <AgendaItem>[],
    int hour = 12,
    int minute = 0,
    AssetBundle? assetBundle,
  }) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final FixedClock clock = FixedClock(localTime(hour, minute));
    adapters = _InMemoryAdapters(clock);
    adaptersPhotos?.call(adapters.photos);
    adaptersPhotos = null;
    for (final Alarm alarm in alarms) {
      await adapters.repository.saveAlarm(alarm);
    }
    for (final KitchenTimer timer in timers) {
      await adapters.kitchen.saveTimer(timer);
    }
    for (final AgendaItem item in agenda) {
      await adapters.agenda.saveEntries(<AgendaEntry>[
        AgendaEntry(item: item, scheduledFrom: DateTime.utc(2026, 11)),
      ]);
    }
    environment = await bootstrapAlba(
      languageCode: 'es',
      adapters: <DependencyModule>[adapters],
      plugins: <AlbaPluginFactory>[
        _applianceMode,
        _language,
        _timeFormat,
        _photoFrame,
        _clock,
        _alarm,
        _batteryGuard,
        _ambientSounds,
        _kitchenTimer,
        _agenda,
        _huaweiGuide,
        _settings,
        (ServiceLocator l, LocalizationCoordinator c) => _BrokenPlugin(),
      ],
      locator: ServiceLocator(),
      localization: LocalizationCoordinator(),
      clock: clock,
      // Uno nuevo por test: `rootBundle` guarda en caché futuros del reloj
      // simulado de un test anterior, que ya no se completan.
      assetBundle: assetBundle ?? PlatformAssetBundle(),
    );
    await tester.pumpWidget(AlbaApp(environment: environment));
    await TestGestures.pumpStreams(tester);
  }

  tearDown(() async {
    await environment.dispose();
    await adapters.repository.close();
    await adapters.scheduler.close();
    await adapters.schedule.close();
    await adapters.battery.close();
    await adapters.thresholds.close();
    await adapters.kitchen.close();
    await adapters.agenda.close();
    await adapters.photos.close();
  });

  testWidgets('arranca en el reloj, sin el plugin que falló', (
    WidgetTester tester,
  ) async {
    await start(tester);

    expect(environment.plugins.map((HomePlugin plugin) => plugin.id), <String>[
      ApplianceModePlugin.pluginId,
      LanguagePlugin.pluginId,
      TimeFormatPlugin.pluginId,
      PhotoFramePlugin.pluginId,
      ClockPlugin.pluginId,
      AlarmPlugin.pluginId,
      BatteryGuardPlugin.pluginId,
      AmbientSoundsPlugin.pluginId,
      KitchenTimerPlugin.pluginId,
      AgendaPlugin.pluginId,
      HuaweiGuidePlugin.pluginId,
      SettingsPlugin.pluginId,
    ]);
    expect(find.text('12:00'), findsOneWidget);
    expect(find.text('miércoles, 18 de noviembre'), findsOneWidget);
  });

  testWidgets('el reloj muestra la próxima alarma y tocarla abre la lista', (
    WidgetTester tester,
  ) async {
    final Alarm work = Alarm(
      id: 'work',
      time: AlarmTime(16, 30),
      label: 'Trabajo',
      soundId: 'sunrise',
    );
    await start(tester, alarms: <Alarm>[work]);

    expect(find.text('16:30'), findsOneWidget);
    expect(find.text('Alarma'), findsOneWidget);
    await tester.tap(find.text('16:30'));
    await tester.pump();
    await tester.pump(TestGestures.transition);
    expect(find.text('Trabajo'), findsOneWidget);
  });

  testWidgets(
    'mantener la hora abre Ajustes, con las ocho secciones y su resumen',
    (WidgetTester tester) async {
      final Alarm work = Alarm(
        id: 'work',
        time: AlarmTime(16, 30),
        label: 'Trabajo',
        soundId: 'sunrise',
      );
      await start(tester, alarms: <Alarm>[work]);

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdClock);
      await gesture.up();
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(find.text('Ajustes'), findsOneWidget);
      String? summary(String title) => tester
          .widget<AppSettingsRow>(find.widgetWithText(AppSettingsRow, title))
          .subtitle;
      expect(summary('Que Huawei no cierre Alba'), 'Pendiente · recomendado');
      expect(
        tester
            .widget<AppSettingsRow>(
              find.widgetWithText(AppSettingsRow, 'Que Huawei no cierre Alba'),
            )
            .attention,
        isTrue,
      );
      expect(summary('Alarmas'), '1 activa · próxima a las 16:30');
      expect(summary('Agenda'), 'Sin recordatorios ni eventos');
      expect(summary('Horario de noche'), 'De 22:30 a 6:45');
      expect(summary('Avisos de batería'), 'Baja al 20 %, alta al 80 %');
      expect(summary('Fotos'), 'La carpeta está vacía');
      expect(summary('Idioma'), 'Español');
      expect(summary('Formato de hora'), '24 horas');
      await adapters.repository.deleteAlarm(work.id);

      await tester.tap(find.text('Alarmas'));
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(find.text('No hay alarmas'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Volver').first);
      await tester.pump();
      await tester.pump(TestGestures.transition);
      await tester.tap(find.text('Fotos'));
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(find.text('La carpeta está vacía'), findsOneWidget);
    },
  );

  testWidgets(
    'todos los textos que se ven son los de la app, no los de los paquetes',
    (WidgetTester tester) async {
      const String mark = MarkedAssetBundle.mark;
      final Alarm work = Alarm(
        id: 'work',
        time: AlarmTime(16, 30),
        label: 'Trabajo',
        soundId: 'sunrise',
      );
      await start(
        tester,
        alarms: <Alarm>[work],
        assetBundle: MarkedAssetBundle(PlatformAssetBundle()),
      );
      final LocalizationCoordinator localization = environment.localization;
      // Los textos de slang son globales: las marcas pasarían al test
      // siguiente.
      addTearDown(() {
        for (final String packageName in injectedTranslationPackages) {
          for (final String languageCode
              in LocalizationCoordinator.supportedLanguageCodes) {
            localization.overrideTranslations(
              packageName,
              languageCode,
              const <String, Object?>{},
            );
          }
        }
        localization.setLanguage(LocalizationCoordinator.defaultLanguageCode);
      });

      for (final String languageCode
          in LocalizationCoordinator.supportedLanguageCodes) {
        localization.setLanguage(languageCode);
        final List<String> fromPackage = <String>[];
        int checked = 0;
        for (final String packageName in injectedTranslationPackages) {
          for (final String key in plainKeys(
            await appTranslations(
              PlatformAssetBundle(),
              packageName,
              languageCode,
            ),
          )) {
            checked++;
            if (!localization.translate(key).startsWith(mark)) {
              fromPackage.add('$packageName ($languageCode): $key');
            }
          }
        }
        expect(checked, greaterThan(250));
        expect(fromPackage, isEmpty);
      }

      // Con plurales, listas y parámetros, que no se pueden pedir por su clave.
      localization.setLanguage('es');
      await tester.pump();
      expect(find.textContaining('${mark}miércoles'), findsWidgets);
      expect(find.textContaining('${mark}noviembre'), findsWidgets);
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdClock);
      await gesture.up();
      await tester.pump();
      await tester.pump(TestGestures.transition);
      final Finder alarmsRow = find.widgetWithText(
        AppSettingsRow,
        '${mark}Alarmas',
      );
      expect(
        tester.widget<AppSettingsRow>(alarmsRow).subtitle,
        contains('${mark}1 activa'),
      );
    },
  );

  testWidgets(
    'desde Ajustes se cambia el idioma y se marca la guía de Huawei',
    (WidgetTester tester) async {
      await start(tester);
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdClock);
      await gesture.up();
      await tester.pump();
      await tester.pump(TestGestures.transition);

      await tester.tap(find.text('Que Huawei no cierre Alba'));
      await tester.pump();
      await tester.pump(TestGestures.transition);
      await tester.tap(find.text('Abrir ajustes'));
      await tester.pump();
      expect(adapters.appLaunch.openCount, 1);
      await tester.tap(find.text('Ya lo hice'));
      await tester.pump();
      expect(await adapters.huaweiGuide.isDone(), isTrue);
      await tester.tap(find.bySemanticsLabel('Volver').first);
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(
        tester
            .widget<AppSettingsRow>(
              find.widgetWithText(AppSettingsRow, 'Que Huawei no cierre Alba'),
            )
            .subtitle,
        'Hecho',
      );

      await tester.tap(find.text('Idioma'));
      await tester.pump();
      await tester.pump(TestGestures.transition);
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(environment.localization.languageCode.value, 'en');
      expect(await adapters.language.get(), 'en');
      await tester.tap(find.bySemanticsLabel('Back').first);
      await tester.pump();
      await tester.pump(TestGestures.transition);
      expect(find.text('Settings'), findsOneWidget);
      expect(
        tester
            .widget<AppSettingsRow>(
              find.widgetWithText(AppSettingsRow, 'Language'),
            )
            .subtitle,
        'English',
      );
      environment.localization.setLanguage('es');
    },
  );

  testWidgets('elegir 12 horas cambia Ajustes y el reloj al momento', (
    WidgetTester tester,
  ) async {
    addTearDown(
      () => TimeFormatCoordinator.instance.formatter = TimeFormatter.hours24,
    );
    await start(tester, hour: 18, minute: 30);
    expect(find.text('18:30'), findsOneWidget);
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(AppClockTime)),
    );
    await tester.pump();
    await tester.pump(TestGestures.holdClock);
    await gesture.up();
    await tester.pump();
    await tester.pump(TestGestures.transition);

    await tester.scrollUntilVisible(
      find.text('Formato de hora'),
      AppSizes.controlLarge,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Formato de hora'));
    await tester.pump();
    await tester.pump(TestGestures.transition);
    await tester.tap(find.text('12 horas'));
    await tester.pump();
    await tester.pump(TestGestures.transition);
    expect(await adapters.timeFormat.get(), TimeFormat.hours12);
    expect(find.text('18:30', skipOffstage: false), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Volver').first);
    await tester.pump();
    await tester.pump(TestGestures.transition);
    expect(
      tester
          .widget<AppSettingsRow>(
            find.widgetWithText(AppSettingsRow, 'Formato de hora'),
          )
          .subtitle,
      '12 horas',
    );
    expect(
      tester
          .widget<AppSettingsRow>(
            find.widgetWithText(AppSettingsRow, 'Horario de noche'),
          )
          .subtitle,
      contains('p. m.'),
    );
    expect(find.text('6:30', skipOffstage: false), findsOneWidget);
  });

  testWidgets(
    'el modo aparato oculta las barras y, enchufado, no deja apagar la pantalla',
    (WidgetTester tester) async {
      await start(tester);
      expect(adapters.display.state, const DisplayState(immersive: true));

      adapters.battery.set(
        const BatteryStatus(
          level: 64,
          state: BatteryChargeState.charging,
          temperatureCelsius: 30,
        ),
      );
      await TestGestures.pumpStreams(tester);

      expect(
        adapters.display.state,
        const DisplayState(keepScreenOn: true, immersive: true),
      );
    },
  );

  testWidgets('el botón de inicio vuelve al reloj desde cualquier pantalla', (
    WidgetTester tester,
  ) async {
    await start(tester);
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(AppClockTime)),
    );
    await tester.pump();
    await tester.pump(TestGestures.holdClock);
    await gesture.up();
    await tester.pump();
    await tester.pump(TestGestures.transition);
    await tester.tap(find.text('Fotos'));
    await tester.pump();
    await tester.pump(TestGestures.transition);
    expect(find.text('La carpeta está vacía'), findsOneWidget);

    // Lo que manda MainActivity al recibir el botón de inicio.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        const MethodCall('pushRouteInformation', <String, Object?>{
          'location': AlbaApp.home,
          'state': null,
        }),
      ),
      (ByteData? reply) {},
    );
    await tester.pump();
    await tester.pump(TestGestures.transition);

    expect(find.text('La carpeta está vacía'), findsNothing);
    expect(find.text('Ajustes'), findsNothing);
    expect(find.byType(AppClockTime), findsOneWidget);
  });

  testWidgets('tras un minuto sin tocar vuelve al reloj', (
    WidgetTester tester,
  ) async {
    await start(tester);
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(AppClockTime)),
    );
    await tester.pump();
    await tester.pump(TestGestures.holdClock);
    await gesture.up();
    await tester.pump();
    await tester.pump(TestGestures.transition);
    await tester.tap(find.text('Fotos'));
    await tester.pump();
    await tester.pump(TestGestures.transition);

    await tester.pump(TestGestures.beforeIdle);
    expect(find.text('La carpeta está vacía'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(TestGestures.transition);
    expect(find.text('La carpeta está vacía'), findsNothing);
    expect(find.text('Ajustes'), findsNothing);
    expect(find.byType(AppClockTime), findsOneWidget);
  });

  testWidgets('no quita la alarma sonando aunque pase un minuto sin tocar', (
    WidgetTester tester,
  ) async {
    final Alarm work = Alarm(
      id: 'work',
      time: AlarmTime(16, 30),
      label: 'Trabajo',
      soundId: 'sunrise',
    );
    await start(tester, alarms: <Alarm>[work]);

    adapters.scheduler.fire(work.id);
    await TestGestures.pumpStreams(tester);
    await tester.pump(TestGestures.transition);
    await tester.pump(TestGestures.afterIdle);
    await tester.pump(TestGestures.transition);

    expect(find.text('Mantén para apagar'), findsOneWidget);
  });

  group('la alarma sonando no se quita de delante', () {
    final Alarm work = Alarm(
      id: 'work',
      time: AlarmTime(16, 30),
      label: 'Trabajo',
      soundId: 'sunrise',
    );

    Future<void> ring(WidgetTester tester) async {
      await start(tester, alarms: <Alarm>[work]);
      adapters.scheduler.fire(work.id);
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);
      expect(find.text('Mantén para apagar'), findsOneWidget);
    }

    Future<void> navigationMessage(WidgetTester tester, MethodCall call) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name,
          SystemChannels.navigation.codec.encodeMethodCall(call),
          null,
        );

    Future<void> settle(WidgetTester tester) async {
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);
      await tester.pump(TestGestures.transition);
    }

    testWidgets('con el botón de inicio vuelve a salir', (
      WidgetTester tester,
    ) async {
      await ring(tester);

      // Lo que manda MainActivity al pulsar inicio.
      await navigationMessage(
        tester,
        const MethodCall('pushRouteInformation', <String, Object?>{
          'location': '/',
        }),
      );
      await settle(tester);

      expect(find.text('Mantén para apagar'), findsOneWidget);
    });

    testWidgets('con el gesto atrás vuelve a salir', (
      WidgetTester tester,
    ) async {
      await ring(tester);

      await navigationMessage(tester, const MethodCall('popRoute'));
      await settle(tester);

      expect(find.text('Mantén para apagar'), findsOneWidget);
    });

    testWidgets('al apagarla vuelve al reloj y no se abre otra vez', (
      WidgetTester tester,
    ) async {
      await ring(tester);

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.text('Mantén para apagar')),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdDismiss);
      await gesture.up();
      await settle(tester);
      await settle(tester);

      expect(find.text('Mantén para apagar'), findsNothing);
      expect(find.byType(AppClockTime), findsOneWidget);
    });
  });

  group('avisos de la agenda', () {
    Future<void> settle(WidgetTester tester) async {
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);
      await tester.pump(TestGestures.transition);
    }

    testWidgets('sale a pantalla completa y «Hecho» vuelve al reloj', (
      WidgetTester tester,
    ) async {
      await start(tester, agenda: <AgendaItem>[_reminder(12)]);
      await settle(tester);
      expect(find.text('Recordatorio de las 12:00'), findsOneWidget);

      await tester.tap(find.text('Hecho'));
      await settle(tester);
      expect(find.byType(AppClockTime), findsOneWidget);
      expect(find.text('Sacar la basura'), findsNothing);
    });

    testWidgets('espera a que se cierre la batería crítica', (
      WidgetTester tester,
    ) async {
      await start(tester, agenda: <AgendaItem>[_reminder(12)]);
      adapters.battery.set(
        const BatteryStatus(
          level: 5,
          state: BatteryChargeState.discharging,
          temperatureCelsius: 30,
        ),
      );
      await settle(tester);
      expect(find.text('Batería crítica · 5 %'), findsOneWidget);
      expect(find.text('Recordatorio de las 12:00'), findsNothing);

      await tester.tap(find.text('Entendido'));
      await settle(tester);
      expect(find.text('Recordatorio de las 12:00'), findsOneWidget);
    });
  });

  testWidgets('las fotos dan al reloj la foto actual', (
    WidgetTester tester,
  ) async {
    adaptersPhotos = (InMemoryPhotoSource photos) =>
        photos.put('playa.jpg', DateTime.utc(2026, 11, 1));
    await start(tester);

    final CurrentPhoto? photo = await tester.runAsync<CurrentPhoto?>(
      () => environment.locator
          .get<CurrentPhotoQuery>()
          .watchCurrentPhoto()
          .first,
    );
    expect(photo?.id, 'playa.jpg');
  });

  testWidgets(
    'cuando suena una alarma abre su pantalla, esté donde esté la app',
    (WidgetTester tester) async {
      final Alarm work = Alarm(
        id: 'work',
        time: AlarmTime(16, 30),
        label: 'Trabajo',
        soundId: 'sunrise',
      );
      await start(tester, alarms: <Alarm>[work]);

      adapters.scheduler.fire(work.id);
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);

      expect(find.text('Mantén para apagar'), findsOneWidget);
    },
  );

  testWidgets('de noche toda la app va en negro y ámbar', (
    WidgetTester tester,
  ) async {
    await start(tester, hour: 23, minute: 17);

    expect(find.text('23:17'), findsOneWidget);
    expect(
      tester.widget<AppClockTime>(find.byType(AppClockTime)).tone,
      AppTone.night,
    );
    expect(
      AppToneScope.of(tester.element(find.byType(AppClockTime))),
      AppTone.night,
    );
  });

  testWidgets('cambia de idioma con el coordinador', (
    WidgetTester tester,
  ) async {
    await start(tester);

    environment.localization.setLanguage('en');
    await TestGestures.pumpStreams(tester);

    expect(find.text('Wednesday, November 18'), findsOneWidget);
  });

  testWidgets('la batería baja sale como banner y bloque en el reloj', (
    WidgetTester tester,
  ) async {
    await start(tester);

    adapters.battery.set(
      const BatteryStatus(
        level: 18,
        state: BatteryChargeState.discharging,
        temperatureCelsius: 30,
      ),
    );
    await TestGestures.pumpStreams(tester);

    expect(find.text('Batería baja · 18 %'), findsOneWidget);
    expect(find.text('18 %'), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    await TestGestures.pumpStreams(tester);
    expect(find.text('Batería baja · 18 %'), findsNothing);
    expect(find.text('18 %'), findsOneWidget);
  });

  testWidgets(
    'la batería crítica abre su pantalla y «Entendido» vuelve al reloj',
    (WidgetTester tester) async {
      await start(tester);

      adapters.battery.set(
        const BatteryStatus(
          level: 5,
          state: BatteryChargeState.discharging,
          temperatureCelsius: 30,
        ),
      );
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);
      expect(find.text('Batería crítica · 5 %'), findsOneWidget);

      await tester.tap(find.text('Entendido'));
      await TestGestures.pumpStreams(tester);
      await tester.pump(TestGestures.transition);
      expect(find.text('12:00'), findsOneWidget);
    },
  );

  group('deslizar entre modos (09.1)', () {
    Future<void> settle(WidgetTester tester) async {
      await TestGestures.pumpStreams(tester);
      // El muelle de la página tarda en asentarse del todo.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
    }

    AppModeDots dots(WidgetTester tester) =>
        tester.widget<AppModeDots>(find.byType(AppModeDots));

    double dotsOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(AppModeDots),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    testWidgets(
      'los puntos se ven siempre, tenues, y del todo mientras se desliza',
      (WidgetTester tester) async {
        await start(tester);

        expect(dots(tester).count, 4);
        expect(dots(tester).index, 1);
        expect(dotsOpacity(tester), ModePagerLayout.restingDots);

        final TestGesture gesture = await tester.startGesture(
          tester.getCenter(find.byType(AppClockTime)),
        );
        await gesture.moveBy(const Offset(60, 0));
        await gesture.moveBy(const Offset(60, 0));
        await tester.pump();
        expect(dotsOpacity(tester), 1);
        await gesture.up();
        await settle(tester);
        expect(dotsOpacity(tester), ModePagerLayout.restingDots);
      },
    );

    testWidgets('la página sigue al dedo', (WidgetTester tester) async {
      await start(tester);
      final double before = tester.getTopLeft(find.byType(AppClockTime)).dx;

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await gesture.moveBy(const Offset(100, 0));
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();

      expect(
        tester.getTopLeft(find.byType(AppClockTime)).dx,
        greaterThan(before + 150),
      );
      await gesture.up();
      await settle(tester);
    });

    testWidgets('hacia la derecha abre Sonidos y hacia la izquierda vuelve', (
      WidgetTester tester,
    ) async {
      await start(tester);

      await tester.fling(
        find.byType(AppClockTime),
        TestGestures.toPreviousMode,
        TestGestures.flingSpeed,
      );
      await settle(tester);
      expect(
        find.text('Toca uno para dormir con él').hitTestable(),
        findsOneWidget,
      );
      expect(dots(tester).index, 0);

      await tester.fling(
        find.text('Toca uno para dormir con él'),
        TestGestures.toNextMode,
        TestGestures.flingSpeed,
      );
      await settle(tester);
      expect(find.text('12:00').hitTestable(), findsOneWidget);
      expect(dots(tester).index, 1);
    });

    testWidgets('hacia la izquierda abre Cocina, a la derecha del reloj', (
      WidgetTester tester,
    ) async {
      await start(tester);

      await tester.fling(
        find.byType(AppClockTime),
        TestGestures.toNextMode,
        TestGestures.flingSpeed,
      );
      await settle(tester);

      expect(find.text('Nada en el fuego').hitTestable(), findsOneWidget);
      expect(dots(tester).index, 2);
    });

    testWidgets(
      'después de Cocina está la Agenda, y el gesto atrás vuelve al reloj',
      (WidgetTester tester) async {
        await start(tester);
        await tester.fling(
          find.byType(AppClockTime),
          TestGestures.toNextMode,
          TestGestures.flingSpeed,
        );
        await settle(tester);
        await tester.fling(
          find.text('Nada en el fuego'),
          TestGestures.toNextMode,
          TestGestures.flingSpeed,
        );
        await settle(tester);
        expect(find.text('Nada en la agenda').hitTestable(), findsOneWidget);
        // El botón no toca los puntos de modo, que aquí se ven siempre.
        expect(
          tester.getBottomLeft(find.widgetWithText(AppButton, 'Nuevo')).dy,
          lessThan(
            tester.getTopLeft(find.byType(AppModeDots)).dy - AppSpacing.s200,
          ),
        );
        expect(dots(tester).index, 3);

        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.text('12:00').hitTestable(), findsOneWidget);
      },
    );

    testWidgets('la Agenda se abre también desde Ajustes y desde su bloque', (
      WidgetTester tester,
    ) async {
      await start(tester, agenda: <AgendaItem>[_reminder(20)]);
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdClock);
      await gesture.up();
      await settle(tester);
      expect(find.text('1 para hoy · próximo a las 20:00'), findsOneWidget);
      await tester.tap(find.text('Agenda'));
      await settle(tester);
      expect(find.text('Hoy, miércoles 18').hitTestable(), findsOneWidget);
      expect(dots(tester).index, 3);

      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.tap(find.text('20:00').hitTestable());
      await settle(tester);
      expect(dots(tester).index, 3);
    });

    testWidgets(
      'un temporizador sale como bloque en el reloj y tocarlo abre Cocina',
      (WidgetTester tester) async {
        final DateTime now = localTime(12, 0);
        await start(
          tester,
          timers: <KitchenTimer>[
            KitchenTimer.running(
              id: 'pasta',
              name: 'Pasta',
              duration: const Duration(minutes: 10),
              endsAt: now.add(const Duration(minutes: 8, seconds: 24)),
              createdAt: now.subtract(const Duration(minutes: 1, seconds: 36)),
            ),
          ],
        );

        expect(find.text('8:24').hitTestable(), findsOneWidget);
        await tester.tap(find.text('8:24'));
        await settle(tester);

        expect(find.text('08:24').hitTestable(), findsOneWidget);
        expect(dots(tester).index, 2);
      },
    );

    testWidgets(
      'un temporizador terminado sale a pantalla completa y «Detener» vuelve',
      (WidgetTester tester) async {
        final DateTime now = localTime(12, 0);
        await start(
          tester,
          timers: <KitchenTimer>[
            KitchenTimer.running(
              id: 'pasta',
              name: 'Pasta',
              duration: const Duration(minutes: 10),
              endsAt: now.subtract(const Duration(seconds: 5)),
              createdAt: now.subtract(const Duration(minutes: 10, seconds: 5)),
            ),
          ],
        );
        await settle(tester);

        expect(find.text('Pasta lista'), findsOneWidget);
        await tester.tap(find.text('Detener'));
        await settle(tester);

        expect(find.text('Pasta lista'), findsNothing);
        expect(find.text('12:00').hitTestable(), findsOneWidget);
      },
    );

    testWidgets('el gesto atrás de Android vuelve de Sonidos al reloj', (
      WidgetTester tester,
    ) async {
      await start(tester);
      await tester.fling(
        find.byType(AppClockTime),
        TestGestures.toPreviousMode,
        TestGestures.flingSpeed,
      );
      await settle(tester);

      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(find.text('12:00').hitTestable(), findsOneWidget);
      expect(dots(tester).index, 1);
    });

    testWidgets('fuera de los modos no se desliza', (
      WidgetTester tester,
    ) async {
      await start(tester);
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppClockTime)),
      );
      await tester.pump();
      await tester.pump(TestGestures.holdClock);
      await gesture.up();
      await settle(tester);
      expect(find.text('Ajustes'), findsOneWidget);

      await tester.fling(
        find.text('Ajustes'),
        TestGestures.toPreviousMode,
        TestGestures.flingSpeed,
      );
      await settle(tester);

      expect(find.text('Ajustes').hitTestable(), findsOneWidget);
    });

    testWidgets(
      'un sonido puesto sale como bloque en el reloj y tocarlo abre Sonidos',
      (WidgetTester tester) async {
        await start(tester, hour: 15);
        await tester.fling(
          find.byType(AppClockTime),
          TestGestures.toPreviousMode,
          TestGestures.flingSpeed,
        );
        await settle(tester);

        await tester.tap(find.text('Lluvia'));
        await settle(tester);
        expect(adapters.playback.state.isPlaying, isTrue);
        await tester.fling(
          find.text('sonando'),
          TestGestures.toNextMode,
          TestGestures.flingSpeed,
        );
        await settle(tester);

        expect(find.text('30 min').hitTestable(), findsOneWidget);
        await tester.tap(find.text('30 min'));
        await settle(tester);
        expect(find.text('sonando').hitTestable(), findsOneWidget);
        expect(dots(tester).index, 0);
      },
    );

    test('solo cuentan los modos cuyo plugin arrancó', () {
      final AlbaModes modes = albaModes.onlyAvailable(<String>{
        ClockRoutes.base,
      });

      expect(modes.routes, <String>[ClockRoutes.base]);
      expect(modes.home, ClockRoutes.base);
      expect(withModePager(const <RouteBase>[], modes), isEmpty);
    });
  });
}
