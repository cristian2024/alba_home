import 'dart:async';

import 'package:async/async.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_audio/testing.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:core_utils/core_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchen_timer_contract/kitchen_timer_contract.dart';
import 'package:kitchen_timer_contract/testing.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_kitchen_timer/src/domain/kitchen_sound.dart';
import 'package:plugin_kitchen_timer/src/domain/kitchen_timer_service.dart';
import 'package:plugin_kitchen_timer/src/domain/use_cases/kitchen_timer_use_cases.dart';
import 'package:plugin_kitchen_timer/src/domain/use_cases/sync_timer_schedule.dart';
import 'package:plugin_kitchen_timer/src/i18n/strings.g.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_ambient.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_format.dart';
import 'package:plugin_kitchen_timer/src/presentation/kitchen/kitchen_cubit.dart';
import 'package:plugin_kitchen_timer/src/presentation/new_timer/new_timer_cubit.dart';
import 'package:time_format/testing.dart';

import 'helpers/harness.dart';

KitchenTimer running(
  String id,
  String name,
  Duration duration, {
  required DateTime now,
  Duration elapsed = Duration.zero,
}) => KitchenTimer.start(
  id: id,
  name: name,
  duration: duration,
  now: now.subtract(elapsed),
);

/// Deja que lleguen los cambios de los streams en memoria.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late Harness harness;

  setUp(() => LocaleSettings.setLocaleRaw('es'));
  tearDown(() => harness.dispose());

  group('arranque', () {
    test(
      'pone los tiempos guardados de 05.1 la primera vez, el primero como el más reciente',
      () async {
        harness = Harness();
        await harness.start();

        final List<SavedTime> saved = await harness.repository.getSavedTimes();
        expect(
          saved.map(
            (SavedTime time) => '${time.name} ${time.duration.inMinutes}',
          ),
          <String>['Pasta 10', 'Huevo pasado 7', 'Arroz 18', 'Té 4'],
        );
      },
    );

    test('no los vuelve a poner si ya hay tiempos guardados', () async {
      harness = Harness();
      await harness.repository.saveSavedTime(
        SavedTime(
          id: 'x',
          name: 'Sopa',
          duration: const Duration(minutes: 20),
          lastUsedAt: local(9, 0),
        ),
      );
      await harness.start();

      expect((await harness.repository.getSavedTimes()).single.name, 'Sopa');
      expect(await harness.repository.savedTimesSeeded(), isTrue);
    });

    test('si se borraron todos, no los vuelve a poner', () async {
      harness = Harness();
      await harness.start();
      for (final SavedTime time in await harness.repository.getSavedTimes()) {
        await harness.dependencies.deleteSaved(time.id);
      }

      await SeedSavedTimes(harness.repository, harness.ids, harness.clock)(
        KitchenFormat.defaultSavedTimes,
      );

      expect(await harness.repository.getSavedTimes(), isEmpty);
    });

    test(
      'tras un reinicio programa lo que sigue en marcha y no anuncia lo que ya terminó',
      () async {
        harness = Harness();
        final List<TimerFinished> finished = <TimerFinished>[];
        harness.events.on<TimerFinished>().listen(finished.add);
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 10),
              now: harness.clock.nowUtc(),
              elapsed: const Duration(minutes: 2),
            ),
            running(
              'té',
              'Té',
              const Duration(minutes: 4),
              now: harness.clock.nowUtc(),
              elapsed: const Duration(minutes: 5),
            ),
          ],
        );
        await settle();

        final List<ScheduledAlarm> scheduled = await harness.scheduler
            .scheduled();
        expect(scheduled.single.id, 'kitchen_timer:pasta');
        expect(
          scheduled.single.at,
          harness.clock.nowUtc().add(const Duration(minutes: 8)),
        );
        expect(scheduled.single.title, 'Pasta lista');
        expect(scheduled.single.body, 'Temporizador de 10 min');
        expect(scheduled.single.soundAsset, KitchenSound.asset);
        expect(harness.dependencies.service.current.finished.single.id, 'té');
        expect(finished, isEmpty);
      },
    );
  });

  group('casos de uso', () {
    test(
      'empezar guarda el temporizador, lo programa y guarda el tiempo con su nombre',
      () async {
        harness = Harness();
        await harness.start();

        final KitchenTimer timer = await harness.dependencies.start(
          name: ' Sopa ',
          duration: const Duration(minutes: 20),
        );

        expect(timer.name, 'Sopa');
        expect(await harness.repository.getTimer(timer.id), timer);
        expect(
          (await harness.scheduler.scheduled()).single.id,
          'kitchen_timer:${timer.id}',
        );
        final SavedTime soup = (await harness.repository.getSavedTimes()).first;
        expect(soup.name, 'Sopa');
        expect(soup.duration, const Duration(minutes: 20));
      },
    );

    test(
      'empezar con un nombre ya guardado lo actualiza y lo sube al principio',
      () async {
        harness = Harness();
        await harness.start();
        harness.clock.advance(const Duration(minutes: 1));

        await harness.dependencies.start(
          name: 'arroz',
          duration: const Duration(minutes: 20),
        );

        final List<SavedTime> saved = await harness.repository.getSavedTimes();
        expect(saved, hasLength(4));
        expect(saved.first.name, 'Arroz');
        expect(saved.first.duration, const Duration(minutes: 20));
      },
    );

    test(
      'editar un tiempo guardado cambia nombre y duración sin moverlo de sitio',
      () async {
        harness = Harness();
        await harness.start();
        final SavedTime rice = (await harness.repository.getSavedTimes())[2];

        expect(
          await harness.dependencies.editSaved(
            rice.id,
            name: ' Arroz integral ',
            duration: const Duration(minutes: 35),
          ),
          isTrue,
        );

        final List<SavedTime> saved = await harness.repository.getSavedTimes();
        expect(saved[2].id, rice.id);
        expect(saved[2].name, 'Arroz integral');
        expect(saved[2].duration, const Duration(minutes: 35));
        expect(
          await harness.dependencies.editSaved(
            'desconocido',
            name: 'Sopa',
            duration: const Duration(minutes: 1),
          ),
          isFalse,
        );
      },
    );

    test('renombrar como otro tiempo guardado deja solo el editado', () async {
      harness = Harness();
      await harness.start();
      final SavedTime tea = (await harness.repository.getSavedTimes()).last;

      await harness.dependencies.editSaved(
        tea.id,
        name: 'pasta',
        duration: const Duration(minutes: 12),
      );

      final List<SavedTime> saved = await harness.repository.getSavedTimes();
      expect(saved.map((SavedTime time) => time.name), <String>[
        'Huevo pasado',
        'Arroz',
        'pasta',
      ]);
      expect(saved.last.id, tea.id);
    });

    test(
      'borrar un tiempo guardado no toca los temporizadores con su nombre',
      () async {
        harness = Harness();
        await harness.start();
        final SavedTime pasta =
            (await harness.repository.getSavedTimes()).first;
        final KitchenTimer timer = await harness.dependencies.startSaved(pasta);

        await harness.dependencies.deleteSaved(pasta.id);

        expect(
          (await harness.repository.getSavedTimes()).map(
            (SavedTime time) => time.name,
          ),
          isNot(contains('Pasta')),
        );
        expect(await harness.repository.getTimer(timer.id), timer);
      },
    );

    test('sin nombre no guarda ningún tiempo', () async {
      harness = Harness();
      await harness.start();

      await harness.dependencies.start(
        name: '  ',
        duration: const Duration(seconds: 45),
      );

      expect(await harness.repository.getSavedTimes(), hasLength(4));
    });

    test('un tiempo guardado empieza con su nombre y su duración', () async {
      harness = Harness();
      await harness.start();
      final SavedTime tea = (await harness.repository.getSavedTimes()).last;

      final KitchenTimer timer = await harness.dependencies.startSaved(tea);

      expect(timer.name, 'Té');
      expect(timer.duration, const Duration(minutes: 4));
    });

    test(
      'pausar cancela lo programado; seguir lo vuelve a programar desde lo que quedaba',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        harness.clock.advance(const Duration(minutes: 3));

        final KitchenTimer paused = (await harness.dependencies.pause(
          timer.id,
        ))!;
        expect(paused.pausedRemaining, const Duration(minutes: 7));
        expect(await harness.scheduler.scheduled(), isEmpty);

        harness.clock.advance(const Duration(hours: 1));
        await harness.dependencies.resume(timer.id);
        expect(
          (await harness.scheduler.scheduled()).single.at,
          harness.clock.nowUtc().add(const Duration(minutes: 7)),
        );
      },
    );

    test(
      '+1 min retrasa lo programado; con un id desconocido no hace nada',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );

        await harness.dependencies.addMinute(timer.id);

        expect(
          (await harness.scheduler.scheduled()).single.at,
          timer.endsAt!.add(const Duration(minutes: 1)),
        );
        expect(await harness.dependencies.addMinute('desconocido'), isNull);
      },
    );

    test(
      '+1 min a uno terminado que suena lo vuelve a programar y deja de sonar',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        harness.clock.advance(const Duration(minutes: 10));
        harness.scheduler.fireDue();

        await harness.dependencies.addMinute(timer.id);

        expect(await harness.scheduler.watchRinging().first, isEmpty);
        expect(
          (await harness.scheduler.scheduled()).single.at,
          harness.clock.nowUtc().add(const Duration(minutes: 1)),
        );
      },
    );

    test(
      'quitar lo borra, lo calla y lo desprograma; deshacer lo vuelve a poner',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );

        final KitchenTimer? removed = await harness.dependencies.remove(
          timer.id,
        );
        expect(removed, timer);
        expect(await harness.repository.getTimers(), isEmpty);
        expect(await harness.scheduler.scheduled(), isEmpty);
        expect(await harness.dependencies.remove(timer.id), isNull);

        await harness.dependencies.restore(timer);
        expect(await harness.repository.getTimers(), <KitchenTimer>[timer]);
        expect(await harness.scheduler.scheduled(), hasLength(1));
      },
    );

    test('parar los terminados deja los que siguen en marcha', () async {
      harness = Harness();
      await harness.start();
      final KitchenTimer pasta = await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 1),
      );
      final KitchenTimer eggs = await harness.dependencies.start(
        name: 'Huevos',
        duration: const Duration(minutes: 2),
      );
      final KitchenTimer rice = await harness.dependencies.start(
        name: 'Arroz',
        duration: const Duration(minutes: 20),
      );
      harness.clock.advance(const Duration(minutes: 3));
      harness.scheduler.fireDue();

      await harness.dependencies.removeFinished();

      expect(
        (await harness.repository.getTimers()).map((KitchenTimer t) => t.id),
        <String>[rice.id],
      );
      expect(await harness.scheduler.watchRinging().first, isEmpty);
      expect(pasta.id, isNot(eggs.id));
    });
  });

  group('sincronización con Android', () {
    test(
      'solo toca los ids de la cocina: deja las alarmas y quita lo que ya no existe',
      () async {
        harness = Harness();
        final DateTime later = harness.clock.nowUtc().add(
          const Duration(hours: 8),
        );
        await harness.scheduler.schedule(
          ScheduledAlarm(
            id: 'alarma-1',
            at: later,
            title: 'Alarma',
            soundAsset: 'a.wav',
          ),
        );
        await harness.scheduler.schedule(
          ScheduledAlarm(
            id: 'kitchen_timer:viejo',
            at: later,
            title: 'Viejo',
            soundAsset: 'a.wav',
          ),
        );
        await harness.scheduler.schedule(
          ScheduledAlarm(
            id: 'kitchen_timer:sonando',
            at: harness.clock.nowUtc().add(const Duration(seconds: 1)),
            title: 'S',
            soundAsset: 'a.wav',
          ),
        );
        await harness.scheduler.schedule(
          ScheduledAlarm(
            id: 'alarma-sonando',
            at: harness.clock.nowUtc().add(const Duration(seconds: 1)),
            title: 'A',
            soundAsset: 'a.wav',
          ),
        );
        harness.scheduler
          ..fire('kitchen_timer:sonando')
          ..fire('alarma-sonando');

        await harness.start();

        expect(
          (await harness.scheduler.scheduled()).map((ScheduledAlarm a) => a.id),
          <String>['alarma-1'],
        );
        expect(
          (await harness.scheduler.watchRinging().first).map(
            (ScheduledAlarm a) => a.id,
          ),
          <String>['alarma-sonando'],
        );
      },
    );

    test('KitchenScheduleIds reconoce sus ids', () {
      harness = Harness();
      expect(KitchenScheduleIds.of('a'), 'kitchen_timer:a');
      expect(KitchenScheduleIds.timerIdOf('kitchen_timer:a'), 'a');
      expect(KitchenScheduleIds.timerIdOf('a'), isNull);
    });
  });

  group('terminado', () {
    test(
      'al llegar la hora publica TimerFinished una sola vez; +1 min lo vuelve a anunciar',
      () async {
        harness = Harness();
        final List<TimerFinished> finished = <TimerFinished>[];
        harness.events.on<TimerFinished>().listen(finished.add);
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );

        harness.advance(const Duration(minutes: 10));
        harness.advance(const Duration(seconds: 1));
        await settle();
        expect(finished, hasLength(1));
        expect(finished.single.timerId, timer.id);
        expect(finished.single.name, 'Pasta');
        expect(finished.single.finishedAt, timer.endsAt);

        await harness.dependencies.addMinute(timer.id);
        harness.advance(const Duration(minutes: 1));
        await settle();
        expect(finished, hasLength(2));
      },
    );

    test('si Android lo hace sonar antes del tic, lo anuncia igual', () async {
      harness = Harness();
      final List<TimerFinished> finished = <TimerFinished>[];
      harness.events.on<TimerFinished>().listen(finished.add);
      await harness.start();
      final KitchenTimer timer = await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 10),
      );

      harness.clock.advance(const Duration(minutes: 10));
      harness.scheduler.fire(KitchenScheduleIds.of(timer.id));
      await settle();

      expect(finished.single.timerId, timer.id);
    });

    test(
      'detenido desde la notificación, se quita como con «Detener»',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer timer = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        expect(
          (await harness.scheduler.scheduled()).single.stopLabel,
          'Detener',
        );

        harness.clock.advance(const Duration(minutes: 10));
        harness.scheduler.fire(KitchenScheduleIds.of(timer.id));
        await settle();
        // El botón de la notificación: Android lo detiene sin pasar por la app.
        await harness.scheduler.stop(KitchenScheduleIds.of(timer.id));
        await settle();

        expect(await harness.repository.getTimer(timer.id), isNull);
      },
    );

    test('alargarlo mientras suena no lo quita al dejar de sonar', () async {
      harness = Harness();
      await harness.start();
      final KitchenTimer timer = await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 10),
      );
      harness.clock.advance(const Duration(minutes: 10));
      harness.scheduler.fire(KitchenScheduleIds.of(timer.id));
      await settle();

      await harness.dependencies.addMinute(timer.id);
      await settle();

      expect(await harness.repository.getTimer(timer.id), isNotNull);
      expect(await harness.scheduler.watchRinging().first, isEmpty);
    });

    test('con alarmas exactas suena por Android, no por la app', () async {
      harness = Harness();
      await harness.start();
      await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 1),
      );

      harness.advance(const Duration(minutes: 1));
      await settle();

      expect(harness.player.state.isPlaying, isFalse);
    });

    test(
      'sin alarmas exactas suena por la app hasta que no queda ninguno terminado',
      () async {
        harness = Harness(
          permissions: const AlarmPermissions(
            exactAlarms: false,
            notifications: true,
            fullScreen: true,
          ),
        );
        await harness.start();
        final KitchenTimer pasta = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 1),
        );
        final KitchenTimer eggs = await harness.dependencies.start(
          name: 'Huevos',
          duration: const Duration(minutes: 1),
        );

        harness.advance(const Duration(minutes: 1));
        await settle();
        expect(harness.player.state.track, KitchenSound.track);
        expect(harness.player.state.loop, isTrue);

        await harness.dependencies.remove(pasta.id);
        await settle();
        expect(harness.player.state.isPlaying, isTrue);
        await harness.dependencies.remove(eggs.id);
        await settle();
        expect(harness.player.state.isPlaying, isFalse);
      },
    );

    test(
      'si el sonido no se puede cargar, lo intenta con el siguiente',
      () async {
        harness = Harness(
          permissions: const AlarmPermissions(
            exactAlarms: false,
            notifications: true,
            fullScreen: true,
          ),
        );
        final InMemoryAudioPlayback broken = InMemoryAudioPlayback(
          unplayableAssets: <String>{KitchenSound.asset},
        );
        final KitchenTimerService service = KitchenTimerService(
          repository: harness.repository,
          scheduler: harness.scheduler,
          clock: harness.clock,
          events: harness.events,
          fallbackPlayer: broken,
        );
        await harness.start();
        await service.start();
        await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 1),
        );
        await settle();

        harness.clock.advance(const Duration(minutes: 1));
        service.tick();
        await settle();
        expect(broken.state.isPlaying, isFalse);

        service.dispose();
        await broken.dispose();
      },
    );

    test('sin reproductor no suena por la app', () async {
      harness = Harness(
        permissions: const AlarmPermissions(
          exactAlarms: false,
          notifications: true,
          fullScreen: true,
        ),
      );
      await harness.start(withAudio: false);
      await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 1),
      );

      harness.advance(const Duration(minutes: 1));
      await settle();

      expect(harness.player.state.isPlaying, isFalse);
    });
  });

  group('ActiveTimersQuery', () {
    final Map<ActiveTimersQuery, Harness> harnesses =
        <ActiveTimersQuery, Harness>{};
    activeTimersQueryContract(
      'KitchenTimerService',
      create: () async {
        harness = Harness();
        await harness.start();
        final ActiveTimersQuery query = harness.locator
            .get<ActiveTimersQuery>();
        harnesses[query] = harness;
        return query;
      },
      start: (ActiveTimersQuery query, String name, Duration duration) async {
        final Harness owner = harnesses[query]!;
        owner.clock.advance(const Duration(seconds: 1));
        return (await owner.dependencies.start(
          name: name,
          duration: duration,
        )).id;
      },
      pause: (ActiveTimersQuery query, String timerId) async =>
          harnesses[query]!.dependencies.pause(timerId),
      remove: (ActiveTimersQuery query, String timerId) async =>
          harnesses[query]!.dependencies.remove(timerId),
      dispose: (ActiveTimersQuery query) async => harnesses.remove(query),
    );

    test(
      'no emite en cada tic, solo cuando cambian los temporizadores',
      () async {
        harness = Harness();
        await harness.start();
        await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        final StreamQueue<List<ActiveTimer>> timers =
            StreamQueue<List<ActiveTimer>>(
              harness.locator.get<ActiveTimersQuery>().watchActiveTimers(),
            );
        expect((await timers.next).single.name, 'Pasta');

        harness.advance(const Duration(seconds: 1));
        harness.advance(const Duration(seconds: 1));
        await settle();
        expect(
          await timers.hasNext.timeout(
            const Duration(milliseconds: 50),
            onTimeout: () => false,
          ),
          isFalse,
        );
        unawaited(timers.cancel());
      },
    );
  });

  group('reloj', () {
    test(
      'un bloque por temporizador: terminados, en marcha y en pausa',
      () async {
        harness = Harness();
        final DateTime now = harness.clock.nowUtc();
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 10),
              now: now,
              elapsed: const Duration(minutes: 1, seconds: 36),
            ),
            running(
              'huevos',
              'Huevos',
              const Duration(minutes: 7),
              now: now,
            ).pause(now.add(const Duration(minutes: 3, seconds: 50))),
            running(
              'té',
              '',
              const Duration(minutes: 4),
              now: now,
              elapsed: const Duration(minutes: 5),
            ),
          ],
        );
        final List<AmbientStatus> statuses = await harness.plugin
            .watchStatuses()
            .first;

        expect(
          statuses.map(
            (AmbientStatus s) => '${s.label} ${s.detail} ${s.priority}',
          ),
          <String>['0:00 Temporizador 2', '8:24 Pasta 10', '3:10 Huevos 12'],
        );
        expect(statuses[1].semanticLabel, 'Pasta: 8 minutos y 24 segundos');
        expect(
          statuses.last.semanticLabel,
          'Huevos, en pausa: 3 minutos y 10 segundos',
        );
        expect(statuses.first.semanticLabel, 'Temporizador listo');
        expect(statuses.first.urgency, AmbientUrgency.warning);
        expect(
          statuses.every((AmbientStatus s) => s.route == KitchenRoutes.base),
          isTrue,
        );
      },
    );

    test(
      'los bloques cuentan cada segundo y no repiten si nada cambia',
      () async {
        harness = Harness();
        await harness.start();
        final StreamQueue<List<AmbientStatus>> statuses =
            StreamQueue<List<AmbientStatus>>(harness.plugin.watchStatuses());
        expect(await statuses.next, isEmpty);
        harness.tick();

        await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        expect((await statuses.next).single.label, '10:00');
        harness.advance(const Duration(seconds: 1));
        expect((await statuses.next).single.label, '9:59');
        await statuses.cancel();
      },
    );

    test(
      'uno terminado: pantalla completa con «Añadir 1 min» y «Detener»',
      () async {
        harness = Harness();
        final DateTime now = harness.clock.nowUtc();
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 10),
              now: now,
              elapsed: const Duration(minutes: 10),
            ),
          ],
        );

        final AmbientAlert alert =
            (await harness.plugin.watchAlerts().first).single;
        expect(alert.id, KitchenAmbientIds.finished);
        expect(alert.priority, 2);
        expect(alert.presentation, AmbientAlertPresentation.fullScreen);
        expect(alert.quietHours, AmbientQuietHoursPolicy.show);
        expect(alert.title, 'Pasta lista');
        expect(alert.message, 'Temporizador de 10 min · terminó a las 13:32');
        expect(alert.actions.map((AmbientAlertAction a) => a.label), <String>[
          'Añadir 1 min',
          'Detener',
        ]);
        expect(alert.route, KitchenRoutes.finished);
      },
    );

    test(
      'dos o más terminados: un solo aviso con «Parar los dos» o «Parar todos»',
      () async {
        harness = Harness();
        final DateTime now = harness.clock.nowUtc();
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 1),
              now: now,
              elapsed: const Duration(minutes: 2),
            ),
            running(
              'huevos',
              'Huevos',
              const Duration(minutes: 1),
              now: now,
              elapsed: const Duration(minutes: 2),
            ),
          ],
        );
        final AmbientAlert two =
            (await harness.plugin.watchAlerts().first).single;
        expect(two.title, 'Dos listos');
        expect(two.message, 'Para cada uno con ✓ o los dos a la vez');
        expect(two.actions.single.label, 'Parar los dos');

        await harness.repository.saveTimer(
          running(
            'arroz',
            'Arroz',
            const Duration(minutes: 1),
            now: now,
            elapsed: const Duration(minutes: 2),
          ),
        );
        await settle();
        final AmbientAlert three =
            (await harness.plugin.watchAlerts().first).single;
        expect(three.title, '3 listos');
        expect(three.message, 'Para cada uno con ✓ o todos a la vez');
        expect(three.actions.single.label, 'Parar todos');
      },
    );

    test('sin terminados no hay aviso', () async {
      harness = Harness();
      await harness.start();

      expect(await harness.plugin.watchAlerts().first, isEmpty);
    });

    test(
      'las acciones del aviso: +1 min, detener y parar todos; las ajenas no hacen nada',
      () async {
        harness = Harness();
        final DateTime now = harness.clock.nowUtc();
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 1),
              now: now,
              elapsed: const Duration(minutes: 2),
            ),
            running(
              'huevos',
              'Huevos',
              const Duration(minutes: 1),
              now: now,
              elapsed: const Duration(minutes: 2),
            ),
          ],
        );

        await harness.plugin.onAction('otro', KitchenAmbientIds.stop);
        expect(await harness.repository.getTimers(), hasLength(2));

        await harness.plugin.onAction(
          KitchenAmbientIds.finished,
          KitchenAmbientIds.addMinute,
        );
        await harness.plugin.onAction(
          KitchenAmbientIds.finished,
          KitchenAmbientIds.stop,
        );
        // Con la misma hora de creación van por id: «huevos» es el primero.
        expect((await harness.repository.getTimers()).single.id, 'huevos');
        expect(
          (await harness.repository.getTimer(
            'huevos',
          ))!.status(harness.clock.nowUtc()),
          KitchenTimerStatus.running,
        );

        harness.advance(const Duration(minutes: 1));
        await harness.plugin.onAction(
          KitchenAmbientIds.finished,
          KitchenAmbientIds.stopAll,
        );
        expect(await harness.repository.getTimers(), isEmpty);

        await harness.plugin.onAction(
          KitchenAmbientIds.finished,
          KitchenAmbientIds.stop,
        );
        await harness.plugin.onAction(
          KitchenAmbientIds.finished,
          KitchenAmbientIds.addMinute,
        );
      },
    );

    test('al cambiar de idioma vuelve a emitir traducido', () async {
      harness = Harness();
      await harness.start();
      await harness.dependencies.start(
        name: '',
        duration: const Duration(minutes: 1),
      );
      final StreamQueue<List<AmbientStatus>> statuses =
          StreamQueue<List<AmbientStatus>>(harness.plugin.watchStatuses());
      expect((await statuses.next).single.detail, 'Temporizador');

      harness.localization.setLanguage('en');
      expect((await statuses.next).single.detail, 'Timer');
      await statuses.cancel();
      harness.localization.setLanguage('es');
    });

    test('datos del plugin', () async {
      harness = Harness();
      expect(harness.plugin.id, 'kitchen_timer');
      expect(harness.plugin.nameKey, 'kitchen.name');
      expect(harness.plugin.descriptionKey, 'kitchen.description');
      expect(harness.plugin.version, '0.2.3');
      expect(harness.plugin.entryRoute, KitchenRoutes.base);
      expect(harness.plugin.icon, isNotNull);
      expect(await harness.plugin.isAvailable(), isTrue);
      await harness.start();
      expect(harness.plugin.routes, hasLength(6));
    });

    test('traduce sus claves y acepta textos de la app', () async {
      harness = Harness();
      await harness.start();
      expect(harness.localization.translate('kitchen.name'), 'Cocina');

      harness.localization.overrideTranslations(
        'kitchen_timer',
        'es',
        <String, Object?>{
          'kitchen': <String, Object?>{'name': 'Fogones'},
        },
      );
      expect(harness.localization.translate('kitchen.name'), 'Fogones');
      harness.localization.overrideTranslations(
        'kitchen_timer',
        'es',
        <String, Object?>{},
      );
      expect(harness.localization.translate('kitchen.title'), 'Cocina');
    });

    test('sin coordinador propio usa el de la app', () {
      harness = Harness();
      final KitchenTimerPlugin plugin = KitchenTimerPlugin(
        locator: harness.locator,
      );
      expect(plugin.id, KitchenTimerPlugin.pluginId);
    });

    test('con tickEvery avanza solo', () async {
      harness = Harness();
      final KitchenTimerPlugin plugin = KitchenTimerPlugin(
        locator: harness.locator,
        localization: harness.localization,
        tickEvery: const Duration(milliseconds: 5),
      );
      harness.locator
        ..registerSingleton<KitchenTimerRepository>(harness.repository)
        ..registerSingleton<AlarmScheduler>(harness.scheduler)
        ..registerSingleton<Clock>(harness.clock);
      await plugin.initialize();
      final KitchenTimerService service = harness.dependencies.service;
      final DateTime before = service.current.now;
      harness.clock.advance(const Duration(seconds: 3));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(service.current.now, before.add(const Duration(seconds: 3)));
      await plugin.dispose();
    });
  });

  group('cubits', () {
    test('StoppedTimer y KitchenSnapshot se comparan por valor', () {
      final DateTime now = local(13, 32);
      final KitchenTimer timer = running(
        'té',
        'Té',
        const Duration(minutes: 4),
        now: now,
      );
      expect(
        StoppedTimer(timer: timer, stoppedAt: now),
        StoppedTimer(timer: timer, stoppedAt: now),
      );
      final KitchenSnapshot snapshot = KitchenSnapshot(
        now: now,
        timers: <KitchenTimer>[timer],
        savedTimes: const <SavedTime>[],
      );
      expect(snapshot.copyWith(), snapshot);
      expect(snapshot.copyWith(timers: <KitchenTimer>[]).timers, isEmpty);
    });

    test('detener deja deshacer 5 s; después desaparece', () async {
      harness = Harness();
      await harness.start();
      final KitchenTimer pasta = await harness.dependencies.start(
        name: 'Pasta',
        duration: const Duration(minutes: 10),
      );
      harness.clock.advance(const Duration(seconds: 1));
      await harness.dependencies.start(
        name: 'Arroz',
        duration: const Duration(minutes: 18),
      );
      final KitchenCubit cubit = KitchenCubit(harness.dependencies);

      await cubit.stop(pasta.id);
      expect(cubit.state.stoppedOf(pasta.id), isNotNull);
      expect(cubit.state.cards.first.id, pasta.id);
      expect(cubit.undoSecondsLeft(cubit.state.stopped.single), 5);

      harness.advance(const Duration(seconds: 3));
      await settle();
      expect(cubit.undoSecondsLeft(cubit.state.stopped.single), 2);
      harness.advance(const Duration(seconds: 2));
      await settle();
      expect(cubit.state.stopped, isEmpty);
      expect(cubit.state.cards, hasLength(1));
      await cubit.close();
    });

    test(
      'deshacer vuelve a poner el temporizador; con un id desconocido no hace nada',
      () async {
        harness = Harness();
        await harness.start();
        final KitchenTimer pasta = await harness.dependencies.start(
          name: 'Pasta',
          duration: const Duration(minutes: 10),
        );
        final KitchenCubit cubit = KitchenCubit(harness.dependencies);

        await cubit.stop(pasta.id);
        await cubit.undo('desconocido');
        await cubit.undo(pasta.id);
        await settle();

        expect(cubit.state.stopped, isEmpty);
        expect(await harness.repository.getTimer(pasta.id), pasta);
        await cubit.stop('desconocido');
        await cubit.stop(pasta.id, undoable: false);
        expect(cubit.state.stopped, isEmpty);
        await cubit.close();
      },
    );

    test(
      'nuevo temporizador: empieza con el tiempo guardado más reciente y lo marca',
      () async {
        harness = Harness();
        await harness.start();
        final NewTimerCubit cubit = NewTimerCubit(harness.dependencies);

        expect(cubit.state.minutes, 10);
        expect(cubit.state.seconds, 0);
        expect(cubit.state.name, 'Pasta');
        expect(cubit.state.isSelected(cubit.state.savedTimes.first), isTrue);

        cubit.setMinutes(150);
        expect(cubit.state.minutes, NewTimerCubit.maxMinutes);
        cubit.setSeconds(-3);
        expect(cubit.state.seconds, 0);
        expect(cubit.state.isSelected(cubit.state.savedTimes.first), isFalse);

        cubit.choose(cubit.state.savedTimes.last);
        expect(cubit.state.name, 'Té');
        expect(cubit.state.duration, const Duration(minutes: 4));
        cubit.setName('  Infusión ');
        expect(cubit.state.name, 'Infusión');

        expect(await cubit.start(), isTrue);
        await settle();
        expect(cubit.state.savedTimes.first.name, 'Infusión');
        await cubit.close();
      },
    );

    test(
      'nuevo temporizador sin tiempos guardados: 5 min sin nombre, y a cero no empieza',
      () async {
        harness = Harness();
        await harness.repository.saveSavedTime(
          SavedTime(
            id: 'x',
            name: 'Sopa',
            duration: const Duration(minutes: 20),
            lastUsedAt: local(9, 0),
          ),
        );
        await harness.start();
        final NewTimerState empty = NewTimerCubit(
          harness.dependencies,
        ).state.copyWith(savedTimes: <SavedTime>[]);
        expect(empty.savedTimes, isEmpty);

        final NewTimerCubit cubit = NewTimerCubit(harness.dependencies);
        cubit
          ..setMinutes(0)
          ..setSeconds(0);
        expect(cubit.state.canStart, isFalse);
        expect(await cubit.start(), isFalse);
        await cubit.close();
      },
    );
  });

  group('formatos', () {
    test('cuentas atrás redondeadas hacia arriba', () {
      harness = Harness();
      expect(
        KitchenFormat.countdown(
          const Duration(minutes: 8, seconds: 23, milliseconds: 400),
        ),
        '08:24',
      );
      expect(KitchenFormat.countdown(const Duration(minutes: 105)), '105:00');
      expect(
        KitchenFormat.compact(const Duration(minutes: 8, seconds: 24)),
        '8:24',
      );
      expect(
        KitchenFormat.compact(const Duration(hours: 1, minutes: 5)),
        '1:05:00',
      );
    });

    test('lectura natural y duraciones', () {
      harness = Harness();
      expect(
        KitchenFormat.spoken(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1 h, 2 minutos y 3 segundos',
      );
      expect(KitchenFormat.spoken(const Duration(seconds: 40)), '40 segundos');
      expect(
        KitchenFormat.duration(const Duration(hours: 1, minutes: 30)),
        '1 h 30 min',
      );
      expect(KitchenFormat.duration(const Duration(minutes: 10)), '10 min');
      expect(
        KitchenFormat.duration(const Duration(minutes: 4, seconds: 30)),
        '4 min 30 s',
      );
      expect(KitchenFormat.duration(const Duration(seconds: 45)), '45 s');
    });

    test('«Quedan 8 min», «Queda 1 min» y «menos de 1 min»', () {
      harness = Harness();
      expect(
        KitchenFormat.left(const Duration(minutes: 8, seconds: 24)),
        'Quedan 8 min',
      );
      expect(
        KitchenFormat.left(const Duration(minutes: 14, seconds: 52)),
        'Quedan 15 min',
      );
      expect(KitchenFormat.left(const Duration(seconds: 50)), 'Queda 1 min');
      expect(
        KitchenFormat.left(const Duration(seconds: 20)),
        'Queda menos de 1 min',
      );
    });

    test('concuerda «listo» con el nombre', () {
      harness = Harness();
      expect(KitchenFormat.readyTitle('Pasta'), 'Pasta lista');
      expect(KitchenFormat.readyTitle('Huevos'), 'Huevos listos');
      expect(KitchenFormat.readyTitle('Galletas'), 'Galletas listas');
      expect(KitchenFormat.readyTitle('Huevo pasado'), 'Huevo pasado listo');
      expect(KitchenFormat.readyTitle(''), 'Temporizador listo');
      expect(KitchenFormat.ready('Pasta'), 'Lista');
      expect(KitchenFormat.ready('Huevos'), 'Listos');
      expect(KitchenFormat.ready('Galletas'), 'Listas');
      expect(KitchenFormat.ready('Arroz'), 'Listo');
      expect(KitchenFormat.stopped('Pasta'), 'Detenida');
      expect(KitchenFormat.stopped('Huevos'), 'Detenidos');
      expect(KitchenFormat.stopped('Galletas'), 'Detenidas');
      expect(KitchenFormat.stopped('Arroz'), 'Detenido');
      expect(KitchenFormat.formOf('Té'), KitchenNameForm.masculine);
    });

    test('resumen de la cocina', () {
      harness = Harness();
      expect(
        KitchenFormat.summary(running: 2, paused: 1),
        '2 en marcha, 1 en pausa',
      );
      expect(KitchenFormat.summary(running: 3, paused: 0), '3 en marcha');
      expect(KitchenFormat.nameSuggestions, <String>[
        'Pasta',
        'Huevos',
        'Arroz',
        'Horno',
      ]);
    });
  });

  test('con 12 horas, las frases dicen «la 1:30 p. m.»', () {
    final DateTime lunch = bogota.localToUtc(2026, 11, 18, 13, 30);
    expect(KitchenFormat.clock(lunch, bogota), 'las 13:30');
    useHours12();
    expect(KitchenFormat.clock(lunch, bogota), 'la 1:30\u00A0p. m.');
  });
}
