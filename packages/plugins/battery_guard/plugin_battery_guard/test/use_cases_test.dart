import 'package:alarm_contract/alarm_contract.dart';
import 'package:alarm_contract/testing.dart';
import 'package:async/async.dart';
import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:core_battery/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';
import 'package:plugin_battery_guard/src/domain/battery_guard_service.dart';
import 'package:plugin_battery_guard/src/domain/battery_threshold_steps.dart';
import 'package:plugin_battery_guard/src/presentation/common/battery_ambient.dart';
import 'package:plugin_battery_guard/src/presentation/common/battery_format.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';
import 'package:time_format/testing.dart';

import 'helpers/harness.dart';

List<BatteryWarningKind> kinds(BatteryGuardSnapshot snapshot) =>
    <BatteryWarningKind>[
      for (final BatteryWarning warning in snapshot.warnings) warning.kind,
    ];

void main() {
  group('BatteryGuardService', () {
    late InMemoryBatteryReader reader;
    late InMemoryBatteryThresholdsRepository repository;
    late InMemoryNextAlarmQuery nextAlarm;
    late FixedClock clock;
    late BatteryGuardService service;

    Future<void> start({
      BatteryStatus? status,
      NextAlarm? next,
      bool withAlarm = true,
    }) async {
      reader = InMemoryBatteryReader(initial: status ?? unplugged(64));
      repository = InMemoryBatteryThresholdsRepository();
      nextAlarm = InMemoryNextAlarmQuery(next: next);
      clock = FixedClock(local(21, 5));
      service = BatteryGuardService(
        reader: reader,
        repository: repository,
        clock: clock,
        nextAlarm: withAlarm ? nextAlarm : null,
      );
      await service.start();
      await pumpEventQueue();
    }

    tearDown(() async {
      service.dispose();
      await reader.close();
      await repository.close();
      await nextAlarm.close();
    });

    test(
      'empieza con la lectura y los umbrales de ahora, sin avisos al 64 %',
      () async {
        await start(next: alarmAt630());

        expect(service.current.status, unplugged(64));
        expect(service.current.thresholds, BatteryThresholds());
        expect(service.current.nextAlarm, alarmAt630());
        expect(service.current.warnings, isEmpty);
      },
    );

    test('cada lectura nueva recalcula los avisos y se emite', () async {
      await start();
      final StreamQueue<BatteryGuardSnapshot> changes =
          StreamQueue<BatteryGuardSnapshot>(service.changes);

      reader.set(unplugged(18));

      expect(kinds(await changes.next), <BatteryWarningKind>[
        BatteryWarningKind.low,
      ]);
      await changes.cancel();
    });

    test('con la alarma de las 6:30, el 22 % no llega (07.5)', () async {
      await start(status: unplugged(22), next: alarmAt630());

      final BatteryWarning warning = service.current.warning(
        BatteryWarningKind.notEnoughForAlarm,
      )!;
      expect(warning.alarmAt, alarmAt630().ringsAt);
      expect(kinds(service.current), <BatteryWarningKind>[
        BatteryWarningKind.notEnoughForAlarm,
      ]);
    });

    test('sin la alarma compuesta no hay «no llega a la alarma»', () async {
      await start(status: unplugged(22), next: alarmAt630(), withAlarm: false);

      expect(service.current.warnings, isEmpty);
    });

    test('la alarma que cambia o desaparece recalcula', () async {
      await start(status: unplugged(22));
      expect(service.current.warnings, isEmpty);

      nextAlarm.next = alarmAt630();
      await pumpEventQueue();
      expect(kinds(service.current), <BatteryWarningKind>[
        BatteryWarningKind.notEnoughForAlarm,
      ]);

      nextAlarm.next = null;
      await pumpEventQueue();
      expect(service.current.warnings, isEmpty);
    });

    test('«Entendido» marca el aviso hasta que deja de cumplirse', () async {
      await start(status: unplugged(18));

      service.acknowledge(BatteryWarningKind.low);
      expect(service.current.warnings.single.acknowledged, isTrue);

      reader.set(charging(18));
      await pumpEventQueue();
      reader.set(unplugged(18));
      await pumpEventQueue();
      expect(service.current.warnings.single.acknowledged, isFalse);
    });

    test('otros umbrales guardados se aplican al momento', () async {
      await start(status: unplugged(22));

      await service.saveThresholds(BatteryThresholds(low: 25));
      await pumpEventQueue();

      expect(service.current.thresholds.low, 25);
      expect(kinds(service.current), <BatteryWarningKind>[
        BatteryWarningKind.low,
      ]);
      expect(await repository.get(), BatteryThresholds(low: 25));
    });

    test(
      'refresh recalcula con la hora: de madrugada el 40 % ya llega a las 6:30',
      () async {
        await start(status: unplugged(40), next: alarmAt630());
        expect(kinds(service.current), <BatteryWarningKind>[
          BatteryWarningKind.notEnoughForAlarm,
        ]);

        clock.advance(const Duration(hours: 5));
        service.refresh();

        expect(service.current.warnings, isEmpty);
      },
    );

    test('sin cambios no emite otra vez', () async {
      await start();
      final List<BatteryGuardSnapshot> emitted = <BatteryGuardSnapshot>[];
      service.changes.listen(emitted.add);

      service.refresh();
      await pumpEventQueue();

      expect(emitted, isEmpty);
    });
  });

  group('BatteryThresholdSteps', () {
    test('sube y baja de 5 en 5 los niveles y de 1 en 1 la temperatura', () {
      final BatteryThresholds thresholds = BatteryThresholds();

      expect(
        BatteryThresholdSteps.step(
          thresholds,
          BatteryThresholdKind.low,
          up: true,
        )!.low,
        25,
      );
      expect(
        BatteryThresholdSteps.step(
          thresholds,
          BatteryThresholdKind.high,
          up: false,
        )!.high,
        75,
      );
      expect(
        BatteryThresholdSteps.step(
          thresholds,
          BatteryThresholdKind.temperature,
          up: true,
        )!.temperature,
        43,
      );
    });

    test('en los límites no da más pasos', () {
      final BatteryThresholds limits = BatteryThresholds(
        low: 40,
        high: 60,
        temperature: 50,
      );

      expect(
        BatteryThresholdSteps.canStep(
          limits,
          BatteryThresholdKind.low,
          up: true,
        ),
        isFalse,
      );
      expect(
        BatteryThresholdSteps.canStep(
          limits,
          BatteryThresholdKind.low,
          up: false,
        ),
        isTrue,
      );
      expect(
        BatteryThresholdSteps.canStep(
          limits,
          BatteryThresholdKind.high,
          up: false,
        ),
        isFalse,
      );
      expect(
        BatteryThresholdSteps.canStep(
          limits,
          BatteryThresholdKind.temperature,
          up: true,
        ),
        isFalse,
      );
      expect(
        BatteryThresholdSteps.step(
          BatteryThresholds(low: 10),
          BatteryThresholdKind.low,
          up: false,
        ),
        isNull,
      );
    });
  });

  group('BatteryGuardPlugin para el reloj', () {
    late Harness harness;

    tearDown(() => harness.dispose());

    settingsSummaryQueryContract(
      'BatteryGuardPlugin',
      create: () async {
        harness = Harness();
        await harness.start();
        return harness.plugin;
      },
      change: (SettingsSummaryQuery query) async {
        await harness.repository.save(BatteryThresholds(low: 30));
        await pumpEventQueue();
      },
    );

    test(
      'resume en Ajustes los umbrales, sin repetirse con cada lectura',
      () async {
        harness = Harness();
        await harness.start();

        expect(
          harness.locator.get<SettingsSummaryQuery>(
            instanceName: BatteryGuardRoutes.settings,
          ),
          same(harness.plugin),
        );
        final StreamQueue<SettingsSummary> summaries =
            StreamQueue<SettingsSummary>(harness.plugin.watchSettingsSummary());
        expect(
          await summaries.next,
          const SettingsSummary('Baja al 20 %, alta al 80 %'),
        );

        harness.reader.set(unplugged(63));
        await pumpEventQueue();
        await harness.repository.save(BatteryThresholds(low: 25, high: 90));
        expect(
          await summaries.next,
          const SettingsSummary('Baja al 25 %, alta al 90 %'),
        );
        await summaries.cancel();
      },
    );

    Future<(List<AmbientStatus>, List<AmbientAlert>)> ambient() async {
      final StreamQueue<List<AmbientStatus>> statuses =
          StreamQueue<List<AmbientStatus>>(harness.plugin.watchStatuses());
      final StreamQueue<List<AmbientAlert>> alerts =
          StreamQueue<List<AmbientAlert>>(harness.plugin.watchAlerts());
      final (List<AmbientStatus>, List<AmbientAlert>) result = (
        await statuses.next,
        await alerts.next,
      );
      await statuses.cancel();
      await alerts.cancel();
      return result;
    }

    test(
      'es fuente de bloques y avisos, sin pantalla propia de modo',
      () async {
        harness = Harness();
        await harness.start();

        expect(harness.plugin, isA<AmbientStatusSource>());
        expect(harness.plugin, isA<AmbientAlertSource>());
        expect(harness.plugin, isNot(isA<HomePluginEntryRoute>()));
        expect(harness.plugin.id, 'battery_guard');
        expect(harness.plugin.nameKey, 'battery.name');
        expect(harness.plugin.descriptionKey, 'battery.description');
        expect(harness.plugin.icon, AppIcons.battery.iconData);
        expect(harness.plugin.version, '0.1.5');
        expect(await harness.plugin.isAvailable(), isTrue);
        final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
            await ambient();
        expect(statuses, isEmpty);
        expect(alerts, isEmpty);
      },
    );

    test(
      'no llega a la alarma (07.5): alarma en riesgo, nivel y banner',
      () async {
        harness = Harness(
          now: local(22, 10),
          status: unplugged(22),
          next: alarmAt630(),
        );
        await harness.start();
        await pumpEventQueue();

        final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
            await ambient();

        expect(
          statuses.map(
            (AmbientStatus s) => (s.label, s.detail, s.priority, s.urgency),
          ),
          <Object>[
            ('6:30', 'En riesgo', 6, AmbientUrgency.warning),
            ('22 %', 'Batería', 6, AmbientUrgency.warning),
          ],
        );
        expect(
          statuses.first.semanticLabel,
          'La alarma de las 6:30 está en riesgo: la batería no llega',
        );
        expect(
          statuses.first.route,
          AlarmPublicRoutes.alarms,
          reason: 'tapa la alarma: lleva a la lista',
        );
        expect(statuses.last.icon, AppIcons.batteryLow.iconData);
        expect(statuses.last.route, BatteryGuardRoutes.settings);
        final AmbientAlert banner = alerts.single;
        expect(banner.title, 'Con 22 % no llega a las 6:30');
        expect(banner.message, 'Conecta el cargador antes de dormir.');
        expect(banner.presentation, AmbientAlertPresentation.banner);
        expect(banner.quietHours, AmbientQuietHoursPolicy.show);
        expect(banner.priority, 6);
        expect(banner.actions.single.label, 'Entendido');
        expect(banner.icon, AppIcons.batteryLow.iconData);
      },
    );

    test(
      'batería baja (07.2): bloque y banner que espera a la mañana',
      () async {
        harness = Harness(
          status: unplugged(18),
          next: NextAlarm(alarmId: 'a1', ringsAt: local(22, 0), label: ''),
        );
        await harness.start();
        await pumpEventQueue();

        final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
            await ambient();

        expect(statuses.single.label, '18 %');
        expect(statuses.single.icon, AppIcons.batteryLow.iconData);
        expect(statuses.single.route, BatteryGuardRoutes.settings);
        expect(alerts.single.title, 'Batería baja · 18 %');
        expect(alerts.single.icon, AppIcons.batteryLow.iconData);
        expect(
          alerts.single.message,
          'Conecta el cargador para que suene la alarma de las 22:00.',
        );
        expect(alerts.single.quietHours, AmbientQuietHoursPolicy.defer);
      },
    );

    test('el icono del nivel sigue a la carga: una, dos o tres rayas', () {
      expect(BatteryLevelIcons.of(0), AppIcons.batteryLow);
      expect(
        BatteryLevelIcons.of(BatteryLevelIcons.mediumFrom - 1),
        AppIcons.batteryLow,
      );
      expect(
        BatteryLevelIcons.of(BatteryLevelIcons.mediumFrom),
        AppIcons.batteryMedium,
      );
      expect(
        BatteryLevelIcons.of(BatteryLevelIcons.fullFrom - 1),
        AppIcons.batteryMedium,
      );
      expect(
        BatteryLevelIcons.of(BatteryLevelIcons.fullFrom),
        AppIcons.batteryFull,
      );
      expect(BatteryLevelIcons.of(100), AppIcons.batteryFull);
    });

    test(
      'no llega a la alarma con la batería llena: tres rayas, no la vacía',
      () async {
        // Alarma a 11 h 30 (dentro de las 12 h): al 50 % con 5 %/h no llega.
        harness = Harness(
          now: local(19, 0),
          status: unplugged(50),
          next: alarmAt630(),
        );
        await harness.start();
        await pumpEventQueue();

        final List<AmbientStatus> statuses = (await ambient()).$1;

        expect(statuses.map((AmbientStatus s) => s.label), <String>[
          '6:30',
          '50 %',
        ]);
        expect(statuses.last.icon, AppIcons.batteryMedium.iconData);
        expect(
          (await ambient()).$2.single.icon,
          AppIcons.batteryMedium.iconData,
          reason: 'el banner también',
        );
      },
    );

    test('una alarma de dentro de días no queda «En riesgo»', () async {
      harness = Harness(
        status: unplugged(100),
        next: NextAlarm(
          alarmId: 'a1',
          ringsAt: local(20, 2, day: 24),
          label: '',
        ),
      );
      await harness.start();
      await pumpEventQueue();

      final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
          await ambient();

      expect(statuses, isEmpty);
      expect(alerts, isEmpty);
    });

    test('batería baja sin alarma pide enchufar pronto', () async {
      harness = Harness(status: unplugged(18));
      await harness.start();

      expect(
        (await ambient()).$2.single.message,
        'Conecta el cargador pronto.',
      );
    });

    test('temperatura (07.4): «43 °C · Teléfono» con o sin cargador', () async {
      harness = Harness(
        now: local(14, 10),
        status: charging(60, temperature: 43.1),
      );
      await harness.start();

      final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
          await ambient();

      expect(statuses.single.label, '43 °C');
      expect(statuses.single.detail, 'Teléfono');
      expect(statuses.single.semanticLabel, 'El teléfono está a 43 °C');
      expect(alerts.single.title, 'El teléfono está caliente · 43 °C');
      expect(
        alerts.single.message,
        'Apártalo del fuego o del sol y desenchúfalo un rato.',
      );
      expect(alerts.single.priority, 7);
    });

    test(
      'carga alta (07.1): solo banner, con «Hecho», que espera a la mañana',
      () async {
        harness = Harness(now: local(16, 20), status: charging(80));
        await harness.start();

        final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
            await ambient();

        expect(statuses, isEmpty);
        expect(alerts.single.title, 'Batería al 80 %');
        expect(alerts.single.message, 'Desenchufa el cargador para cuidarla.');
        expect(alerts.single.actions.single.label, 'Hecho');
        expect(alerts.single.urgency, AmbientUrgency.normal);
        expect(alerts.single.quietHours, AmbientQuietHoursPolicy.defer);
      },
    );

    test(
      'crítica (07.3): pantalla completa con su ruta y bloque urgente',
      () async {
        harness = Harness(status: unplugged(5), next: alarmAt630());
        await harness.start();
        await pumpEventQueue();

        final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
            await ambient();

        expect(statuses.single.urgency, AmbientUrgency.urgent);
        expect(statuses.single.icon, AppIcons.batteryAlert.iconData);
        expect(statuses.single.priority, 3);
        final AmbientAlert critical = alerts.single;
        expect(critical.presentation, AmbientAlertPresentation.fullScreen);
        expect(critical.route, BatteryGuardRoutes.critical);
        expect(critical.title, 'Batería crítica · 5 %');
        expect(
          critical.message,
          'Conecta el cargador: sin él, la alarma de las 6:30 no sonará. Te lo recuerdo al 3 %.',
        );
      },
    );

    test('«Entendido» quita el banner y deja el bloque', () async {
      harness = Harness(status: unplugged(18));
      await harness.start();
      final AmbientAlert banner = (await ambient()).$2.single;

      await harness.plugin.onAction(banner.id, 'acknowledge');
      await harness.plugin.onAction('otro.plugin', 'acknowledge');
      await harness.plugin.onAction(banner.id, 'otra');

      final (List<AmbientStatus> statuses, List<AmbientAlert> alerts) =
          await ambient();
      expect(statuses.single.label, '18 %');
      expect(alerts, isEmpty);
    });

    test('los bloques y avisos siguen a la batería', () async {
      harness = Harness();
      await harness.start();
      final StreamQueue<List<AmbientAlert>> alerts =
          StreamQueue<List<AmbientAlert>>(harness.plugin.watchAlerts());
      expect(await alerts.next, isEmpty);

      harness.reader.set(unplugged(18));

      expect(
        (await alerts.next).single.id,
        BatteryAmbientIds.alert(BatteryWarningKind.low),
      );
      await alerts.cancel();
    });

    test('al cambiar de idioma, los textos llegan en inglés', () async {
      harness = Harness(status: unplugged(18));
      await harness.start();
      final StreamQueue<List<AmbientAlert>> alerts =
          StreamQueue<List<AmbientAlert>>(harness.plugin.watchAlerts());
      await alerts.next;

      harness.localization.setLanguage('en');

      final AmbientAlert banner = (await alerts.next).single;
      expect(banner.title, 'Low battery · 18%');
      expect(banner.actions.single.label, 'Got it');
      await alerts.cancel();
      harness.localization.setLanguage('es');
    });
  });

  test('con 12 horas, las frases dicen «la 1:30 p. m.»', () {
    final DateTime lunch = bogota.localToUtc(2026, 11, 18, 13, 30);
    expect(BatteryFormat.clock(lunch, bogota), 'las 13:30');
    useHours12();
    expect(BatteryFormat.clock(lunch, bogota), 'la 1:30\u00A0p. m.');
  });
}
