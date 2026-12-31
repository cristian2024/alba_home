import 'package:clock_contract/clock_contract.dart';
import 'package:clock_contract/testing.dart';
import 'package:test/test.dart';

void main() {
  nightModeQueryContract(
    'InMemoryNightModeQuery',
    create: () async => InMemoryNightModeQuery(),
    setPhase: (NightModeQuery query, NightPhase phase) async =>
        (query as InMemoryNightModeQuery).phase = phase,
    dispose: (NightModeQuery query) =>
        (query as InMemoryNightModeQuery).close(),
  );

  nightHoursQueryContract(
    'InMemoryNightHoursQuery',
    create: () async => InMemoryNightHoursQuery(),
    setHours: (NightHoursQuery query, NightHours hours) async =>
        (query as InMemoryNightHoursQuery).hours = hours,
    dispose: (NightHoursQuery query) =>
        (query as InMemoryNightHoursQuery).close(),
  );

  test('NightHours sabe qué horas son de noche, cruce o no la medianoche', () {
    final int Function(int, [int]) at = NightHoursSamples.minutesOfDay;

    final NightHours crossing = NightHoursSamples.standard;
    expect(crossing.includes(at(22, 29)), isFalse);
    expect(crossing.includes(at(22, 30)), isTrue);
    expect(crossing.includes(at(0)), isTrue);
    expect(crossing.includes(at(6, 44)), isTrue);
    expect(crossing.includes(at(6, 45)), isFalse);

    final NightHours sameDay = NightHoursSamples.sameDay;
    expect(sameDay.includes(at(0, 59)), isFalse);
    expect(sameDay.includes(at(1)), isTrue);
    expect(sameDay.includes(at(2)), isFalse);
  });

  test('NightHours rechaza horas imposibles', () {
    final int one = NightHoursSamples.minutesOfDay(1);
    expect(() => NightHours(start: one, end: one), throwsArgumentError);
    expect(() => NightHours(start: -1, end: one), throwsArgumentError);
    expect(
      () => NightHours(start: 0, end: Duration.minutesPerDay),
      throwsArgumentError,
    );
  });

  test('InMemoryNightModeQuery empieza con lo que se le pasa', () async {
    final InMemoryNightModeQuery query = InMemoryNightModeQuery(
      phase: NightPhase.night,
    );

    expect(query.phase, NightPhase.night);
    await query.close();
  });

  test('NightPhase se compara por valor y dice si es de noche', () {
    final DateTime at = DateTime.utc(2026, 11, 19, 3, 30);
    const NightPhase dawn = NightPhase(stage: NightStage.dawn, darkness: 0.25);

    expect(NightPhase.night.isNight, isTrue);
    expect(NightPhase.day.isNight, isFalse);
    expect(dawn.isNight, isFalse);
    expect(
      NightPhase(stage: NightStage.dusk, darkness: 0.5, nightStartsAt: at),
      NightPhase(stage: NightStage.dusk, darkness: 0.5, nightStartsAt: at),
    );
    expect(
      dawn,
      isNot(const NightPhase(stage: NightStage.dawn, darkness: 0.5)),
    );
    expect(dawn.toString(), contains('dawn'));
  });
}
