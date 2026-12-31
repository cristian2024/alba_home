import 'package:async/async.dart';
import 'package:test/test.dart';

import '../night_hours.dart';
import '../night_hours_query.dart';
import 'night_hours_samples.dart';

/// Tests de contrato de [NightHoursQuery]. Toda implementación debe pasarlos.
///
/// - [create] devuelve una consulta con el horario
///   [NightHoursSamples.standard] (de 22:30 a 6:45).
/// - [setHours] cambia el horario.
/// - [dispose], si se da, la libera al terminar.
void nightHoursQueryContract(
  String implementation, {
  required Future<NightHoursQuery> Function() create,
  required Future<void> Function(NightHoursQuery query, NightHours hours)
  setHours,
  Future<void> Function(NightHoursQuery query)? dispose,
}) {
  group('NightHoursQuery ($implementation)', () {
    late NightHoursQuery query;

    setUp(() async => query = await create());
    tearDown(() async => dispose?.call(query));

    test('emite el horario al suscribirse y cada cambio', () async {
      final StreamQueue<NightHours> hours = StreamQueue<NightHours>(
        query.watchNightHours(),
      );
      expect(await hours.next, NightHoursSamples.standard);

      await setHours(query, NightHoursSamples.later);
      await expectLater(hours, emitsThrough(NightHoursSamples.later));
      await hours.cancel();
    });

    test('un suscriptor nuevo recibe el horario actual', () async {
      await setHours(query, NightHoursSamples.later);

      expect(await query.watchNightHours().first, NightHoursSamples.later);
    });
  });
}
