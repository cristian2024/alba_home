import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:battery_guard_domain/testing.dart';
import 'package:test/test.dart';

final DateTime t0 = DateTime.utc(2026, 11, 19, 3, 10);

BatteryStatus unplugged(int level, {double temperature = 30}) =>
    BatteryStatus(level: level, state: BatteryChargeState.discharging, temperatureCelsius: temperature);

BatteryStatus charging(int level, {double temperature = 30}) =>
    BatteryStatus(level: level, state: BatteryChargeState.charging, temperatureCelsius: temperature);

void main() {
  batteryThresholdsRepositoryContract(
    'InMemoryBatteryThresholdsRepository',
    create: () async => InMemoryBatteryThresholdsRepository(),
    dispose: (BatteryThresholdsRepository repository) => (repository as InMemoryBatteryThresholdsRepository).close(),
  );

  group('BatteryThresholds', () {
    test('por defecto los de Penpot y valida los rangos', () {
      final BatteryThresholds thresholds = BatteryThresholds();

      expect(thresholds.low, 20);
      expect(thresholds.high, 80);
      expect(thresholds.temperature, 42);
      expect(() => BatteryThresholds(low: 5), throwsArgumentError);
      expect(() => BatteryThresholds(low: 45), throwsArgumentError);
      expect(() => BatteryThresholds(high: 100), throwsArgumentError);
      expect(() => BatteryThresholds(temperature: 37), throwsArgumentError);
      expect(thresholds.copyWith(), thresholds);
      expect(thresholds.copyWith(low: 30, high: 90, temperature: 45), BatteryThresholds(low: 30, high: 90, temperature: 45));
      expect(thresholds.toString(), contains('80'));
    });
  });

  group('DischargeTracker', () {
    test('sin datos supone el consumo por defecto', () {
      final DischargeTracker tracker = DischargeTracker();

      expect(tracker.ratePerHour, 5);
      expect(tracker.levelAfter(22, const Duration(hours: 4)), 2);
    });

    test('aprende la pendiente con media hora y dos puntos de bajada', () {
      final DischargeTracker tracker = DischargeTracker()
        ..record(unplugged(60), t0)
        ..record(unplugged(59), t0.add(const Duration(minutes: 40)));
      expect(tracker.ratePerHour, 5, reason: 'aún no baja 2 puntos');

      tracker.record(unplugged(57), t0.add(const Duration(hours: 1)));
      expect(tracker.ratePerHour, 3);
    });

    test('enchufar recuerda lo aprendido y empieza otro tramo; subir el nivel también', () {
      final DischargeTracker tracker = DischargeTracker()
        ..record(unplugged(60), t0)
        ..record(unplugged(56), t0.add(const Duration(hours: 1)))
        ..record(charging(56), t0.add(const Duration(hours: 1)));
      expect(tracker.ratePerHour, 4);

      tracker
        ..record(unplugged(70), t0.add(const Duration(hours: 3)))
        ..record(unplugged(80), t0.add(const Duration(hours: 4)));
      expect(tracker.ratePerHour, 4, reason: 'un nivel que sube empieza otro tramo');

      tracker.record(charging(80), t0.add(const Duration(hours: 4)));
      expect(tracker.ratePerHour, 4);
    });
  });

  group('BatteryGuard', () {
    late BatteryGuard guard;
    final BatteryThresholds thresholds = BatteryThresholds();

    setUp(() => guard = BatteryGuard());

    List<BatteryWarningKind> kinds(BatteryStatus status, {DateTime? alarm, DateTime? now}) => <BatteryWarningKind>[
          for (final BatteryWarning warning
              in guard.evaluate(status: status, thresholds: thresholds, now: now ?? t0, nextAlarmAt: alarm))
            warning.kind,
        ];

    test('sin nada que avisar, ninguno', () {
      expect(kinds(unplugged(60)), isEmpty);
      expect(kinds(charging(50)), isEmpty);
    });

    test('crítica al 5 % sin cargador; con cargador, nada', () {
      expect(kinds(unplugged(5)), <BatteryWarningKind>[BatteryWarningKind.critical]);
      expect(kinds(charging(5)), isEmpty);
    });

    test('baja por debajo del umbral y por encima de la crítica', () {
      expect(kinds(unplugged(18)), <BatteryWarningKind>[BatteryWarningKind.low]);
      expect(kinds(unplugged(20)), <BatteryWarningKind>[BatteryWarningKind.low]);
      expect(kinds(unplugged(21)), isEmpty);
    });

    test('carga alta con el cargador puesto', () {
      expect(kinds(charging(80)), <BatteryWarningKind>[BatteryWarningKind.high]);
      expect(kinds(const BatteryStatus(level: 100, state: BatteryChargeState.full)), <BatteryWarningKind>[BatteryWarningKind.high]);
      expect(kinds(unplugged(90)), isEmpty);
    });

    test('temperatura con o sin cargador, y sin lectura no avisa', () {
      final List<BatteryWarning> hot = guard.evaluate(status: charging(50, temperature: 43), thresholds: thresholds, now: t0);
      expect(hot.single.kind, BatteryWarningKind.hot);
      expect(hot.single.temperatureCelsius, 43);
      expect(kinds(unplugged(50, temperature: 42)), <BatteryWarningKind>[BatteryWarningKind.hot]);
      expect(kinds(const BatteryStatus(level: 50, state: BatteryChargeState.discharging)), isEmpty);
    });

    test('no llega a la alarma si llegaría por debajo del 5 % (07.5)', () {
      final DateTime alarm = t0.add(const Duration(hours: 8, minutes: 20));
      final List<BatteryWarning> warnings =
          guard.evaluate(status: unplugged(22), thresholds: thresholds, now: t0, nextAlarmAt: alarm);

      expect(warnings.single.kind, BatteryWarningKind.notEnoughForAlarm);
      expect(warnings.single.alarmAt, alarm);
      expect(warnings.single.level, 22);
      expect(kinds(unplugged(60), alarm: alarm), isEmpty);
      expect(kinds(charging(22), alarm: alarm), isEmpty);
      expect(kinds(unplugged(22), alarm: t0.subtract(const Duration(minutes: 1))), isEmpty, reason: 'ya pasó');
      expect(kinds(unplugged(4), alarm: alarm), <BatteryWarningKind>[BatteryWarningKind.critical]);
    });

    test('no llega a la alarma solo mira las alarmas de las próximas 12 horas', () {
      final DateTime atHorizon = t0.add(BatteryThresholds.alarmHorizon);
      final DateTime pastHorizon = atHorizon.add(const Duration(minutes: 1));
      final DateTime inFiveDays = t0.add(const Duration(days: 5, hours: 4));

      expect(kinds(unplugged(50), alarm: atHorizon), <BatteryWarningKind>[BatteryWarningKind.notEnoughForAlarm]);
      expect(kinds(unplugged(50), alarm: pastHorizon), isEmpty);
      expect(kinds(unplugged(100), alarm: inFiveDays), isEmpty, reason: 'con la batería llena no está en riesgo');
      expect(kinds(unplugged(18), alarm: inFiveDays), <BatteryWarningKind>[BatteryWarningKind.low]);
    });

    test('van por prioridad', () {
      final DateTime alarm = t0.add(const Duration(hours: 8));
      expect(
        kinds(unplugged(18, temperature: 45), alarm: alarm),
        <BatteryWarningKind>[BatteryWarningKind.notEnoughForAlarm, BatteryWarningKind.hot, BatteryWarningKind.low],
      );
    });

    test('«Entendido» lo oculta hasta que deja de cumplirse', () {
      guard.evaluate(status: unplugged(18), thresholds: thresholds, now: t0);
      guard.acknowledge(BatteryWarningKind.low);
      guard.acknowledge(BatteryWarningKind.high);

      expect(guard.evaluate(status: unplugged(17), thresholds: thresholds, now: t0).single.acknowledged, isTrue);
      guard.evaluate(status: charging(30), thresholds: thresholds, now: t0);
      expect(guard.evaluate(status: unplugged(19), thresholds: thresholds, now: t0).single.acknowledged, isFalse);
    });

    test('la crítica aceptada vuelve al 3 %, pero no si se aceptó por debajo', () {
      guard.evaluate(status: unplugged(5), thresholds: thresholds, now: t0);
      guard.acknowledge(BatteryWarningKind.critical);
      expect(guard.evaluate(status: unplugged(4), thresholds: thresholds, now: t0).single.acknowledged, isTrue);

      final BatteryWarning reminder = guard.evaluate(status: unplugged(3), thresholds: thresholds, now: t0).single;
      expect(reminder.acknowledged, isFalse);
      guard.acknowledge(BatteryWarningKind.critical);
      expect(guard.evaluate(status: unplugged(2), thresholds: thresholds, now: t0).single.acknowledged, isTrue);
    });

    test('BatteryWarning se compara por valor', () {
      const BatteryWarning low = BatteryWarning(kind: BatteryWarningKind.low, level: 18);

      expect(low, const BatteryWarning(kind: BatteryWarningKind.low, level: 18));
      expect(low, isNot(const BatteryWarning(kind: BatteryWarningKind.low, level: 18, acknowledged: true)));
      expect(low.toString(), contains('low'));
    });
  });

  test('InMemoryBatteryThresholdsRepository empieza con los umbrales que se le pasan', () async {
    final BatteryThresholds custom = BatteryThresholds(low: 30);
    final InMemoryBatteryThresholdsRepository repository = InMemoryBatteryThresholdsRepository(thresholds: custom);

    expect(await repository.get(), custom);
    await repository.close();
  });
}
