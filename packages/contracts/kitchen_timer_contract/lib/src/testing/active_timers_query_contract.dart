import 'package:async/async.dart';
import 'package:test/test.dart';

import '../active_timer.dart';
import '../active_timers_query.dart';

/// Tests de contrato de [ActiveTimersQuery]. Toda implementación debe
/// pasarlos.
///
/// - [create] devuelve una consulta sin temporizadores.
/// - [start] crea un temporizador en marcha de [duration] llamado [name] y
///   devuelve su id.
/// - [pause] pone en pausa el temporizador [timerId].
/// - [remove] lo quita (detenido o dado por visto).
/// - [dispose], si se da, libera la consulta al terminar.
void activeTimersQueryContract(
  String implementation, {
  required Future<ActiveTimersQuery> Function() create,
  required Future<String> Function(ActiveTimersQuery query, String name, Duration duration) start,
  required Future<void> Function(ActiveTimersQuery query, String timerId) pause,
  required Future<void> Function(ActiveTimersQuery query, String timerId) remove,
  Future<void> Function(ActiveTimersQuery query)? dispose,
}) {
  group('ActiveTimersQuery ($implementation)', () {
    late ActiveTimersQuery query;

    setUp(() async => query = await create());
    tearDown(() async => dispose?.call(query));

    test('sin temporizadores emite una lista vacía', () async {
      expect(await query.watchActiveTimers().first, isEmpty);
    });

    test('emite cada temporizador nuevo, en pausa y quitado, en orden de creación', () async {
      final StreamQueue<List<ActiveTimer>> timers = StreamQueue<List<ActiveTimer>>(query.watchActiveTimers());
      expect(await timers.next, isEmpty);

      final String pasta = await start(query, 'Pasta', const Duration(minutes: 10));
      await expectLater(
        timers,
        emitsThrough(
          predicate<List<ActiveTimer>>(
            (List<ActiveTimer> list) =>
                list.length == 1 &&
                list.single.timerId == pasta &&
                list.single.name == 'Pasta' &&
                list.single.duration == const Duration(minutes: 10) &&
                !list.single.isPaused &&
                list.single.endsAt!.isUtc,
            'Pasta en marcha',
          ),
        ),
      );

      final String eggs = await start(query, 'Huevos', const Duration(minutes: 7));
      await expectLater(
        timers,
        emitsThrough(
          predicate<List<ActiveTimer>>(
            (List<ActiveTimer> list) => list.map((ActiveTimer t) => t.timerId).join(',') == '$pasta,$eggs',
            'Pasta y Huevos',
          ),
        ),
      );

      await pause(query, eggs);
      await expectLater(
        timers,
        emitsThrough(
          predicate<List<ActiveTimer>>(
            (List<ActiveTimer> list) => list.length == 2 && list.last.isPaused && list.last.endsAt == null,
            'Huevos en pausa',
          ),
        ),
      );

      await remove(query, pasta);
      await expectLater(
        timers,
        emitsThrough(
          predicate<List<ActiveTimer>>(
            (List<ActiveTimer> list) => list.length == 1 && list.single.timerId == eggs,
            'solo Huevos',
          ),
        ),
      );
      await timers.cancel();
    });

    test('un suscriptor nuevo recibe lo actual', () async {
      final String pasta = await start(query, 'Pasta', const Duration(minutes: 10));

      final List<ActiveTimer> current = await query.watchActiveTimers().first;
      expect(current.single.timerId, pasta);
    });
  });
}
