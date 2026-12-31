import 'package:async/async.dart';
import 'package:test/test.dart';

import '../night_hours.dart';
import '../night_hours_query.dart';

/// Tests de contrato de [NightHoursQuery]. Toda implementación debe pasarlos.
///
/// - [create] devuelve una consulta con el horario de 22:30 a 6:45.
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
    final NightHours standard = NightHours(
      start: 22 * 60 + 30,
      end: 6 * 60 + 45,
    );
    final NightHours later = NightHours(start: 23 * 60, end: 8 * 60);

    setUp(() async => query = await create());
    tearDown(() async => dispose?.call(query));

    test('emite el horario al suscribirse y cada cambio', () async {
      final StreamQueue<NightHours> hours = StreamQueue<NightHours>(
        query.watchNightHours(),
      );
      expect(await hours.next, standard);

      await setHours(query, later);
      await expectLater(hours, emitsThrough(later));
      await hours.cancel();
    });

    test('un suscriptor nuevo recibe el horario actual', () async {
      await setHours(query, later);

      expect(await query.watchNightHours().first, later);
    });
  });
}
