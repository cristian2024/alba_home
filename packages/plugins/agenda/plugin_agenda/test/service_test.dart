import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:clock_contract/testing.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_alarm_scheduler/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_agenda/src/domain/agenda_board.dart';
import 'package:plugin_agenda/src/domain/agenda_service.dart';
import 'package:plugin_agenda/src/domain/agenda_sound.dart';

import 'helpers/harness.dart';

/// Una alarma de otro plugin.
ScheduledAlarm foreign(DateTime at) => ScheduledAlarm(
  id: 'alarma-1',
  at: at,
  title: 'Alarma',
  soundAsset: 'alarma.wav',
);

/// Tarda en programar, como Android.
class _SlowScheduler extends InMemoryAlarmScheduler {
  _SlowScheduler({required super.clock});

  @override
  Future<void> schedule(ScheduledAlarm alarm) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await super.schedule(alarm);
  }
}

void main() {
  late Harness harness;

  Future<void> start(
    List<AgendaItem> items, {
    DateTime? now,
    Stream<bool>? holdAlerts,
  }) async {
    harness = Harness(now: now, holdAlerts: holdAlerts);
    await harness.start(<AgendaEntry>[
      for (final AgendaItem item in items) entry(item),
    ]);
  }

  /// Lleva el reloj a [now] y hace sonar lo que tocaba, como Android.
  Future<void> ringAt(DateTime now) async {
    harness.clock.advance(now.difference(harness.clock.nowUtc()));
    harness.scheduler.fireDue();
    await harness.settle();
    harness.service.tick();
    await harness.settle();
  }

  Future<List<String>> ringing() async => <String>[
    for (final ScheduledAlarm alarm
        in await harness.scheduler.watchRinging().first)
      alarm.title,
  ];

  tearDown(() => harness.dispose());

  group('Programar', () {
    test(
      'deja en Android el próximo aviso de cada cosa, con sus textos',
      () async {
        await start(<AgendaItem>[reminder('Basura'), event('Médico')]);

        expect(await harness.scheduled(), <String, String>{
          'Basura': '18T20:00',
          'Médico': '18T14:00',
        });
        final ScheduledAlarm alarm =
            (await harness.scheduler.scheduled()).first;
        expect(alarm.body, 'Empieza en 1 h · de 15:00 a 16:00');
        expect(alarm.stopLabel, 'Entendido');
        expect(alarm.soundAsset, AgendaSound.asset);
      },
    );

    test('al terminar de arrancar ya está programado', () async {
      await start(const <AgendaItem>[]);
      final _SlowScheduler scheduler = _SlowScheduler(clock: harness.clock);
      addTearDown(scheduler.close);
      await harness.repository.saveEntries(<AgendaEntry>[
        entry(reminder('Basura')),
      ]);
      final AgendaService service = AgendaService(
        repository: harness.repository,
        scheduler: scheduler,
        clock: harness.clock,
        wallClock: bogota,
        texts: (AgendaOccurrence occurrence, DateTime at) =>
            (title: occurrence.item.name, body: null, stop: null),
      );
      addTearDown(service.dispose);

      await service.start();
      expect((await scheduler.scheduled()).single.title, 'Basura');
    });

    test('de noche no suena, salvo que se pida', () async {
      await start(<AgendaItem>[
        reminder('Callado', hour: 23),
        reminder('Medicina', hour: 23, minute: 30, soundsAtNight: true),
      ]);

      expect(await harness.scheduled(), <String, String>{
        'Medicina': '18T23:30',
      });
    });

    test('al cambiar el horario de noche se vuelve a programar', () async {
      await start(<AgendaItem>[reminder('Callado', hour: 23)]);
      harness.nightHours.hours = NightHours(
        start: NightHoursSamples.minutesOfDay(23, 30),
        end: NightHoursSamples.minutesOfDay(7),
      );
      await harness.settle();

      expect(await harness.scheduled(), <String, String>{
        'Callado': '18T23:00',
      });
    });

    test('no toca lo de otros plugins', () async {
      harness = Harness();
      await harness.scheduler.schedule(foreign(local(18, 0)));
      await harness.start(<AgendaEntry>[entry(reminder('Basura'))]);
      await harness.service.delete('Basura', november(18));
      await harness.settle();

      expect(await harness.scheduled(), <String, String>{'Alarma': '18T18:00'});
    });

    test('hecho antes de su hora, no avisa; al deshacer, sí', () async {
      await start(<AgendaItem>[reminder('Basura')]);
      await harness.service.done('Basura', november(18));
      await harness.settle();
      expect(await harness.scheduled(), isEmpty);

      await harness.service.undo(harness.board.recent.single);
      await harness.settle();
      expect(await harness.scheduled(), <String, String>{'Basura': '18T20:00'});
      expect(harness.board.recent, isEmpty);
    });

    test('borra lo que ya no tiene nada por delante', () async {
      await start(<AgendaItem>[event('Médico')]);
      await harness.goTo(local(16, 0, second: 1));

      expect(await harness.repository.getEntries(), isEmpty);
    });
  });

  group('Avisos', () {
    test(
      'un recordatorio sin respuesta se calla al minuto, avisa otra vez y queda pendiente',
      () async {
        await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
        await ringAt(local(20, 0));
        expect(harness.board.alerts.single.item.name, 'Basura');
        expect(await ringing(), <String>['Basura']);

        await harness.goTo(local(20, 1));
        expect(harness.board.alerts, isEmpty);
        expect(await ringing(), isEmpty);
        expect(
          harness.board.unsnoozedPending.single.item.name,
          'Basura',
          reason: 'callarse no lo marca como hecho',
        );
        expect(await harness.scheduled(), <String, String>{
          'Basura': '18T20:10',
        });

        await ringAt(local(20, 10));
        expect(harness.board.alerts, hasLength(1));
        await harness.goTo(local(20, 11));
        expect(harness.board.alerts, isEmpty);
        expect(await harness.scheduled(), isEmpty);
        expect(harness.board.unsnoozedPending, hasLength(1));
      },
    );

    test('«Hecho» lo cierra, lo calla y lo quita de la lista', () async {
      await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
      await ringAt(local(20, 0));
      await harness.service.respond(harness.board.alerts.single);
      await harness.settle();

      expect(harness.board.alerts, isEmpty);
      expect(await ringing(), isEmpty);
      expect(harness.board.list.isEmpty, isTrue);
      expect(harness.board.recent.single.kind, RecentKind.done);
    });

    test('el botón de la notificación vale por «Hecho»', () async {
      await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
      await ringAt(local(20, 0));
      final ScheduledAlarm alarm =
          (await harness.scheduler.watchRinging().first).single;
      await harness.scheduler.stop(alarm.id);
      await harness.settle();

      expect(harness.board.alerts, isEmpty);
      expect(harness.board.recent.single.kind, RecentKind.done);
    });

    test('posponer 10 minutos vuelve a avisar a esa hora', () async {
      await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
      await ringAt(local(20, 0));
      final OpenAlert alert = harness.board.alerts.single;
      harness.service.attend(alert.id);
      await harness.settle();
      expect(await ringing(), isEmpty, reason: 'se calla mientras se elige');
      expect(harness.board.alerts, hasLength(1));

      await harness.service.snooze(
        'Basura',
        alert.occurrence.day,
        AgendaSnooze.tenMinutes,
      );
      await harness.settle();
      expect(harness.board.alerts, isEmpty);
      expect(harness.board.unsnoozedPending, isEmpty);
      expect(await harness.scheduled(), <String, String>{'Basura': '18T20:10'});
      await ringAt(local(20, 10));
      expect(harness.board.alerts, hasLength(1));
    });

    test(
      '«Recordar al empezar» avisa otra vez cuando empieza el evento',
      () async {
        await start(<AgendaItem>[event('Médico')], now: local(13, 59));
        await ringAt(local(14, 0));
        await harness.service.remindAtStart(harness.board.alerts.single);
        await harness.settle();

        expect(harness.board.alerts, isEmpty);
        expect(await harness.scheduled(), <String, String>{
          'Médico': '18T15:00',
        });
        await ringAt(local(15, 0));
        expect(harness.board.alerts, hasLength(1));
      },
    );

    test('de noche se abre sin sonar', () async {
      await start(<AgendaItem>[
        reminder('Callado', hour: 23),
      ], now: local(22, 59));
      await ringAt(local(23, 0));

      expect(harness.board.alerts.single.isSilent, isTrue);
      expect(await ringing(), isEmpty);
    });

    test(
      'al arrancar abre el de hace menos de un minuto y no los anteriores',
      () async {
        await start(<AgendaItem>[
          reminder('Ahora'),
          reminder('Antes', hour: 19),
        ], now: local(20, 0, second: 20));

        expect(harness.board.alerts.single.item.name, 'Ahora');
        expect(harness.board.unsnoozedPending, hasLength(2));
      },
    );

    test('borrarlo con el aviso abierto lo cierra', () async {
      await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
      await ringAt(local(20, 0));
      await harness.service.delete('Basura', november(18));
      await harness.settle();

      expect(harness.board.alerts, isEmpty);
      expect(await ringing(), isEmpty);
    });
  });

  group('Espera', () {
    test(
      'con la alarma sonando espera callado y sale después, con su minuto entero',
      () async {
        await start(<AgendaItem>[reminder('Basura')], now: local(19, 59));
        await harness.scheduler.schedule(foreign(local(20, 0)));
        await ringAt(local(20, 0));
        expect(harness.board.alerts.single.isHeld, isTrue);
        expect(harness.board.visibleAlerts, isEmpty);
        expect(await ringing(), <String>['Alarma']);

        await harness.goTo(local(20, 5));
        expect(
          harness.board.alerts,
          hasLength(1),
          reason: 'esperando no caduca',
        );
        await harness.scheduler.stop('alarma-1');
        await harness.settle();
        expect(harness.board.visibleAlerts, hasLength(1));
        await ringAt(local(20, 5, second: 1));
        expect(await ringing(), <String>['Basura']);

        await harness.goTo(local(20, 5, second: 59));
        expect(harness.board.alerts, hasLength(1));
        await harness.goTo(local(20, 6));
        expect(harness.board.alerts, isEmpty);
        expect(await ringing(), isEmpty);
      },
    );

    test('también espera cuando lo pide la app', () async {
      final StreamController<bool> hold = StreamController<bool>();
      await start(
        <AgendaItem>[reminder('Basura')],
        now: local(19, 59),
        holdAlerts: hold.stream,
      );
      hold.add(true);
      await harness.settle();
      await ringAt(local(20, 0));
      expect(harness.board.visibleAlerts, isEmpty);
      expect(await ringing(), isEmpty);

      hold.add(false);
      await harness.settle();
      expect(harness.board.visibleAlerts, hasLength(1));
      await hold.close();
    });
  });

  test(
    '«Deshacer» dura ${AgendaService.undoWindow.inSeconds} segundos',
    () async {
      await start(<AgendaItem>[reminder('Basura')]);
      await harness.service.done('Basura', november(18));
      await harness.settle();
      await harness.goTo(local(13, 34, second: 4));
      expect(harness.board.recent, hasLength(1));
      await harness.goTo(local(13, 34, second: 5));
      expect(harness.board.recent, isEmpty);
    },
  );
}
