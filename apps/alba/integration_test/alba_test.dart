import 'package:agenda_domain/agenda_domain.dart';
import 'package:alarm_domain/alarm_domain.dart';
import 'package:alba/src/alba_composition.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'helpers/phone_harness.dart';
import 'helpers/phone_timings.dart';

/// Lo que solo se puede comprobar en un Android de verdad: que los adaptadores
/// arrancan juntos, que lo guardado sobrevive a un reinicio de la app y que
/// las alarmas y los temporizadores suenan a su hora.
///
/// Van en el ambiente de pruebas, el que se usa sin `--flavor`: al acabar,
/// Flutter desinstala la app que ha probado.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('arrancan todos los plugins con los adaptadores de verdad', (
    WidgetTester tester,
  ) async {
    final PhoneHarness phone = PhoneHarness(tester);
    await phone.seed();
    await phone.start();

    expect(
      phone.environment.plugins,
      hasLength(albaPlugins.length),
      reason: 'algún plugin falló al iniciar',
    );
    expect((await phone.scheduler.permissions()).canRing, isTrue);

    await phone.cleanUp();
  });

  testWidgets(
    'una alarma creada en pantalla sigue ahí y programada al volver a abrir Alba',
    (WidgetTester tester) async {
      final PhoneHarness phone = PhoneHarness(tester);
      await phone.seed();
      await phone.start();

      await phone.hold(find.byType(AppClockTime), PhoneTimings.holdClock);
      await phone.tap(find.text('Alarmas'));
      await phone.tap(find.text('Nueva alarma'));
      await phone.tap(find.text('Guardar'));
      final Alarm created = (await phone.alarms.getAlarms()).single;
      await phone.stop();
      await phone.start();

      expect((await phone.alarms.getAlarms()).single, created);
      final ScheduledAlarm scheduled =
          (await phone.scheduler.scheduled()).single;
      expect(scheduled.id, created.id);
      expect(scheduled.at, created.onceAt);

      await phone.cleanUp();
    },
  );

  testWidgets(
    'la alarma suena a su hora, solo responde a sus botones y vuelve tras posponerla',
    (WidgetTester tester) async {
      final PhoneHarness phone = PhoneHarness(tester);
      // Otra activa y más temprana: al reprogramarla, `alarm` repite lo que
      // suena, y eso llegó a borrar la posposición.
      final Alarm earlier = Alarm(
        id: 'earlier',
        time: AlarmTime(0, 0),
        label: 'Temprana',
        soundId: 'sunrise',
        repeat: Weekday.everyDay,
      );
      final Alarm ringing = Alarm(
        id: 'ringing',
        time: AlarmTime(23, 59),
        label: 'Prueba',
        soundId: 'sunrise',
        snooze: PhoneTimings.snooze,
      ).armedFor(DateTime.now().add(PhoneTimings.alarmIn));
      await phone.seed(alarms: <Alarm>[earlier, ringing]);
      await phone.start();
      final Finder dismiss = find.text('Mantén para apagar');

      await phone.waitFor(dismiss, timeout: PhoneTimings.ringsSoon);
      await phone.settle();
      expect(
        DateTime.now().toUtc().isBefore(ringing.onceAt!),
        isFalse,
        reason: 'sonó antes de su hora',
      );
      await tester.tap(find.text('23:59'), warnIfMissed: false);
      await phone.settle();
      expect(dismiss, findsOneWidget);
      expect((await phone.alarms.getSession())!.isSnoozed, isFalse);

      await phone.tap(find.text('Posponer 1 min'));
      await phone.waitUntil(
        () => dismiss.evaluate().isEmpty,
        reason: 'la pantalla de la alarma no se cerró',
      );
      await phone.settle();
      final AlarmSession? snoozed = await phone.alarms.getSession();
      expect(snoozed?.isSnoozed, isTrue, reason: 'se perdió la posposición');
      final List<ScheduledAlarm> scheduled = await phone.scheduler.scheduled();
      expect(
        scheduled
            .singleWhere((ScheduledAlarm alarm) => alarm.id == ringing.id)
            .at
            .difference(snoozed!.snoozedUntil!)
            .inSeconds,
        0,
      );

      await phone.waitFor(dismiss, timeout: PhoneTimings.ringsInAMinute);
      await phone.settle();
      await phone.hold(dismiss, PhoneTimings.holdDismiss);
      await phone.waitUntil(
        () => dismiss.evaluate().isEmpty,
        reason: 'la alarma no se apagó',
      );
      expect(await phone.alarms.getSession(), isNull);
      expect((await phone.alarms.getAlarm(ringing.id))!.enabled, isFalse);
      expect(await phone.scheduler.watchRinging().first, isEmpty);

      await phone.cleanUp();
    },
  );

  testWidgets('un temporizador de cocina avisa al terminar y se detiene', (
    WidgetTester tester,
  ) async {
    final PhoneHarness phone = PhoneHarness(tester);
    await phone.seed(
      savedTimes: <SavedTime>[
        SavedTime(
          id: 'test',
          name: 'Prueba',
          duration: PhoneTimings.kitchenTimer,
          lastUsedAt: DateTime.now().toUtc(),
        ),
      ],
    );
    await phone.start();

    await tester.fling(
      find.byType(AppClockTime),
      PhoneTimings.toNextMode,
      PhoneTimings.flingSpeed,
    );
    await phone.tap(find.text('Prueba'));
    final Finder stop = find.text('Detener');
    await phone.waitFor(stop, timeout: PhoneTimings.ringsSoon);
    await phone.settle();
    await phone.waitUntil(
      () => stop.evaluate().isNotEmpty,
      reason: 'el aviso no se quedó delante',
    );
    expect(await phone.scheduler.watchRinging().first, isNotEmpty);

    await phone.tap(stop);
    await phone.waitUntil(
      () => stop.evaluate().isEmpty,
      reason: 'el aviso no se cerró',
    );
    expect(await phone.kitchen.getTimers(), isEmpty);
    expect(await phone.scheduler.watchRinging().first, isEmpty);

    await phone.cleanUp();
  });

  testWidgets(
    'un recordatorio guardado avisa a su hora, se pospone y «Hecho» lo quita',
    (WidgetTester tester) async {
      final PhoneHarness phone = PhoneHarness(tester);
      final DateTime soon = DateTime.now().add(PhoneTimings.reminderIn);
      final DateTime at = DateTime(
        soon.year,
        soon.month,
        soon.day,
        soon.hour,
        soon.minute,
      );
      await phone.seed(
        agenda: <AgendaEntry>[
          AgendaEntry(
            item: AgendaItem.reminder(
              id: 'test',
              name: 'Recordatorio de prueba',
              firstDay: DateTime.utc(at.year, at.month, at.day),
              time: AgendaTime(at.hour, at.minute),
              soundsAtNight: true,
            ),
            scheduledFrom: DateTime.now().toUtc(),
          ),
        ],
      );
      await phone.start();
      expect((await phone.scheduler.scheduled()).single.at, at.toUtc());

      // Por su título: con la batería llena, su aviso también tiene un «Hecho».
      final Finder alert = find.textContaining('Recordatorio de las');
      await phone.waitFor(alert, timeout: PhoneTimings.ringsInAMinute);
      await phone.settle();
      expect(find.text('Recordatorio de prueba'), findsWidgets);
      expect(
        DateTime.now().isBefore(at),
        isFalse,
        reason: 'avisó antes de su hora',
      );
      expect(await phone.scheduler.watchRinging().first, isNotEmpty);

      await phone.tap(find.text('Posponer'));
      await phone.tap(find.text('En 1 h'));
      await phone.waitUntil(
        () => alert.evaluate().isEmpty,
        reason: 'el aviso no se cerró',
      );
      final DateTime snoozedUntil =
          (await phone.agenda.getEntries()).single.snoozedUntil!;
      expect(
        (await phone.scheduler.scheduled()).single.at
            .difference(snoozedUntil)
            .inSeconds,
        0,
      );
      expect(await phone.scheduler.watchRinging().first, isEmpty);

      await phone.stop();
      await phone.start();
      expect(
        (await phone.agenda.getEntries()).single.snoozedUntil,
        snoozedUntil,
      );
      await tester.fling(
        find.byType(AppClockTime),
        PhoneTimings.toNextMode,
        PhoneTimings.flingSpeed,
      );
      await phone.settle();
      await phone.settle();
      await tester.flingFrom(
        PhoneTimings.kitchenHeader,
        PhoneTimings.toNextMode,
        PhoneTimings.flingSpeed,
      );
      await phone.tap(
        find.descendant(
          of: find.byType(AppAgendaRow),
          matching: find.text('Hecho'),
        ),
      );
      await phone.waitUntil(
        () => find.text('Deshacer').evaluate().isNotEmpty,
        reason: 'no quedó hecho',
      );
      await phone.settle();
      expect(await phone.scheduler.scheduled(), isEmpty);

      await phone.cleanUp();
    },
  );
}
