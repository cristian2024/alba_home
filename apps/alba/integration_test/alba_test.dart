import 'package:alarm_domain/alarm_domain.dart';
import 'package:alba/src/alba_composition.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'helpers/phone_harness.dart';

/// Lo que solo se puede comprobar en un Android de verdad: que los adaptadores
/// arrancan juntos, que lo guardado sobrevive a un reinicio de la app y que
/// las alarmas y los temporizadores suenan a su hora.
///
/// Van en el ambiente de pruebas, el que se usa sin `--flavor`: al acabar,
/// Flutter desinstala la app que ha probado.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('arrancan todos los plugins con los adaptadores de verdad', (WidgetTester tester) async {
    final PhoneHarness phone = PhoneHarness(tester);
    await phone.seed();
    await phone.start();

    expect(phone.environment.plugins, hasLength(albaPlugins.length), reason: 'algún plugin falló al iniciar');
    expect((await phone.scheduler.permissions()).canRing, isTrue);

    await phone.cleanUp();
  });

  testWidgets('una alarma creada en pantalla sigue ahí y programada al volver a abrir Alba', (
    WidgetTester tester,
  ) async {
    final PhoneHarness phone = PhoneHarness(tester);
    await phone.seed();
    await phone.start();

    await phone.hold(find.byType(AppClockTime), const Duration(milliseconds: 2200));
    await phone.tap(find.text('Alarmas'));
    await phone.tap(find.text('Nueva alarma'));
    await phone.tap(find.text('Guardar'));
    final Alarm created = (await phone.alarms.getAlarms()).single;
    await phone.stop();
    await phone.start();

    expect((await phone.alarms.getAlarms()).single, created);
    final ScheduledAlarm scheduled = (await phone.scheduler.scheduled()).single;
    expect(scheduled.id, created.id);
    expect(scheduled.at, created.onceAt);

    await phone.cleanUp();
  });

  testWidgets('la alarma suena a su hora, solo responde a sus botones y vuelve tras posponerla', (
    WidgetTester tester,
  ) async {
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
      snooze: const Duration(minutes: 1),
    ).armedFor(DateTime.now().add(const Duration(seconds: 12)));
    await phone.seed(alarms: <Alarm>[earlier, ringing]);
    await phone.start();
    final Finder dismiss = find.text('Mantén para apagar');

    await phone.waitFor(dismiss, timeout: const Duration(seconds: 30));
    await phone.settle();
    expect(DateTime.now().toUtc().isBefore(ringing.onceAt!), isFalse, reason: 'sonó antes de su hora');
    await tester.tap(find.text('23:59'), warnIfMissed: false);
    await phone.settle();
    expect(dismiss, findsOneWidget);
    expect((await phone.alarms.getSession())!.isSnoozed, isFalse);

    await phone.tap(find.text('Posponer 1 min'));
    await phone.waitUntil(() => dismiss.evaluate().isEmpty, reason: 'la pantalla de la alarma no se cerró');
    await phone.settle();
    final AlarmSession? snoozed = await phone.alarms.getSession();
    expect(snoozed?.isSnoozed, isTrue, reason: 'se perdió la posposición');
    final List<ScheduledAlarm> scheduled = await phone.scheduler.scheduled();
    expect(
      scheduled.singleWhere((ScheduledAlarm alarm) => alarm.id == ringing.id).at.difference(snoozed!.snoozedUntil!).inSeconds,
      0,
    );

    await phone.waitFor(dismiss, timeout: const Duration(seconds: 90));
    await phone.settle();
    await phone.hold(dismiss, const Duration(milliseconds: 1200));
    await phone.waitUntil(() => dismiss.evaluate().isEmpty, reason: 'la alarma no se apagó');
    expect(await phone.alarms.getSession(), isNull);
    expect((await phone.alarms.getAlarm(ringing.id))!.enabled, isFalse);
    expect(await phone.scheduler.watchRinging().first, isEmpty);

    await phone.cleanUp();
  });

  testWidgets('un temporizador de cocina avisa al terminar y se detiene', (WidgetTester tester) async {
    final PhoneHarness phone = PhoneHarness(tester);
    await phone.seed(
      savedTimes: <SavedTime>[
        SavedTime(id: 'test', name: 'Prueba', duration: const Duration(seconds: 6), lastUsedAt: DateTime.now().toUtc()),
      ],
    );
    await phone.start();

    await tester.fling(find.byType(AppClockTime), const Offset(-400, 0), 1500);
    await phone.tap(find.text('Prueba'));
    final Finder stop = find.text('Detener');
    await phone.waitFor(stop, timeout: const Duration(seconds: 30));
    await phone.settle();
    await phone.waitUntil(() => stop.evaluate().isNotEmpty, reason: 'el aviso no se quedó delante');
    expect(await phone.scheduler.watchRinging().first, isNotEmpty);

    await phone.tap(stop);
    await phone.waitUntil(() => stop.evaluate().isEmpty, reason: 'el aviso no se cerró');
    expect(await phone.kitchen.getTimers(), isEmpty);
    expect(await phone.scheduler.watchRinging().first, isEmpty);

    await phone.cleanUp();
  });
}
