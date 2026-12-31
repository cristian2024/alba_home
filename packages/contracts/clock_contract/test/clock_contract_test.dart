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
    final NightHours crossing = NightHours(
      start: 22 * 60 + 30,
      end: 6 * 60 + 45,
    );
    expect(crossing.includes(22 * 60 + 29), isFalse);
    expect(crossing.includes(22 * 60 + 30), isTrue);
    expect(crossing.includes(0), isTrue);
    expect(crossing.includes(6 * 60 + 44), isTrue);
    expect(crossing.includes(6 * 60 + 45), isFalse);

    final NightHours sameDay = NightHours(start: 60, end: 120);
    expect(sameDay.includes(59), isFalse);
    expect(sameDay.includes(60), isTrue);
    expect(sameDay.includes(120), isFalse);
  });

  test('NightHours rechaza horas imposibles', () {
    expect(() => NightHours(start: 60, end: 60), throwsArgumentError);
    expect(() => NightHours(start: -1, end: 60), throwsArgumentError);
    expect(
      () => NightHours(start: 0, end: NightHours.minutesPerDay),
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
