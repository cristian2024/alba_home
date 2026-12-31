import 'package:agenda_domain/agenda_domain.dart';
import 'package:alarm_domain/alarm_domain.dart';
import 'package:alba/src/alba_app.dart';
import 'package:alba/src/alba_bootstrap.dart';
import 'package:alba/src/alba_composition.dart';
import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import 'phone_timings.dart';

/// Alba en el teléfono con sus adaptadores de verdad: Isar, el paquete
/// `alarm`, la batería y la pantalla. Aquí el tiempo es real:
/// [WidgetTester.pump] espera lo que se le pide.
class PhoneHarness {
  PhoneHarness(this.tester);

  static const Duration _frame = Duration(milliseconds: 100);

  final WidgetTester tester;
  AlbaEnvironment? _environment;

  AlbaEnvironment get environment => _environment!;
  AlarmRepository get alarms => environment.locator.get<AlarmRepository>();
  AlarmScheduler get scheduler => environment.locator.get<AlarmScheduler>();
  AgendaRepository get agenda => environment.locator.get<AgendaRepository>();
  KitchenTimerRepository get kitchen =>
      environment.locator.get<KitchenTimerRepository>();

  /// Deja los datos vacíos y guarda los de la prueba, sin plugins todavía: al
  /// arrancar los encuentran como si ya estuvieran de antes.
  Future<void> seed({
    List<Alarm> alarms = const <Alarm>[],
    List<SavedTime> savedTimes = const <SavedTime>[],
    List<AgendaEntry> agenda = const <AgendaEntry>[],
  }) async {
    await _bootstrap(plugins: const <AlbaPluginFactory>[]);
    await _clear();
    for (final Alarm alarm in alarms) {
      await this.alarms.saveAlarm(alarm);
    }
    await this.agenda.saveEntries(agenda);
    await kitchen.markSavedTimesSeeded();
    for (final SavedTime time in savedTimes) {
      await kitchen.saveSavedTime(time);
    }
    await stop();
  }

  /// Arranca Alba como `main` y espera al reloj.
  Future<void> start() async {
    await _bootstrap(plugins: albaPlugins);
    await tester.pumpWidget(AlbaApp(environment: environment));
    await waitFor(find.byType(AppClockTime));
  }

  /// Cierra la app y suelta la base de datos. Lo programado en Android sigue.
  Future<void> stop() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await _environment?.dispose();
    _environment = null;
  }

  /// Quita del teléfono lo que la prueba haya dejado sonando o programado.
  Future<void> cleanUp() async {
    await stop();
    await _bootstrap(plugins: const <AlbaPluginFactory>[]);
    await _clear();
    await stop();
  }

  /// Espera a que aparezca [finder]; falla si no lo hace en [timeout].
  Future<void> waitFor(
    Finder finder, {
    Duration timeout = PhoneTimings.appears,
  }) => waitUntil(
    () => finder.evaluate().isNotEmpty,
    timeout: timeout,
    reason: 'no apareció: $finder',
  );

  /// Espera a que se cumpla [condition]; falla con [reason] si no se cumple en
  /// [timeout].
  Future<void> waitUntil(
    bool Function() condition, {
    required String reason,
    Duration timeout = PhoneTimings.appears,
  }) async {
    final Stopwatch elapsed = Stopwatch()..start();
    while (!condition()) {
      if (elapsed.elapsed > timeout) {
        fail(reason);
      }
      await tester.pump(_frame);
    }
  }

  /// Toca [finder] cuando se pueda y deja terminar la transición. Mientras la
  /// página de un modo se desliza, los toques se ignoran.
  Future<void> tap(Finder finder) async {
    await waitFor(finder);
    await settle();
    await waitFor(finder.hitTestable());
    await tester.tap(finder);
    await settle();
  }

  /// Mantiene pulsado [finder] durante [duration].
  Future<void> hold(Finder finder, Duration duration) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(finder),
    );
    await tester.pump(_frame);
    await tester.pump(duration);
    await gesture.up();
    await settle();
  }

  /// Lo que dura una transición. `pumpAndSettle` no termina: el reloj se
  /// redibuja siempre.
  Future<void> settle() async {
    for (int i = 0; i < 7; i++) {
      await tester.pump(_frame);
    }
  }

  Future<void> _bootstrap({required List<AlbaPluginFactory> plugins}) async =>
      _environment = await bootstrapAlba(
        languageCode: 'es',
        plugins: plugins,
        locator: ServiceLocator(),
        localization: LocalizationCoordinator(),
      );

  Future<void> _clear() async {
    for (final ScheduledAlarm scheduled
        in await scheduler.watchRinging().first) {
      await scheduler.stop(scheduled.id);
    }
    for (final ScheduledAlarm scheduled in await scheduler.scheduled()) {
      await scheduler.cancel(scheduled.id);
    }
    await alarms.saveSession(null);
    for (final Alarm alarm in await alarms.getAlarms()) {
      await alarms.deleteAlarm(alarm.id);
    }
    for (final AgendaEntry entry in await agenda.getEntries()) {
      await agenda.deleteEntry(entry.item.id);
    }
    for (final KitchenTimer timer in await kitchen.getTimers()) {
      await kitchen.deleteTimer(timer.id);
    }
    for (final SavedTime time in await kitchen.getSavedTimes()) {
      await kitchen.deleteSavedTime(time.id);
    }
  }
}
