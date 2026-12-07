import 'package:kitchen_timer_contract/kitchen_timer_contract.dart';
import 'package:kitchen_timer_contract/testing.dart';
import 'package:test/test.dart';

void main() {
  final DateTime at = DateTime.utc(2026, 11, 18, 18, 30);
  int created = 0;

  activeTimersQueryContract(
    'InMemoryActiveTimersQuery',
    create: () async => InMemoryActiveTimersQuery(),
    start: (ActiveTimersQuery query, String name, Duration duration) async {
      final InMemoryActiveTimersQuery memory = query as InMemoryActiveTimersQuery;
      final String id = 't${created++}';
      memory.timers = <ActiveTimer>[
        ...memory.timers,
        ActiveTimer(timerId: id, name: name, duration: duration, endsAt: at.add(duration)),
      ];
      return id;
    },
    pause: (ActiveTimersQuery query, String timerId) async {
      final InMemoryActiveTimersQuery memory = query as InMemoryActiveTimersQuery;
      memory.timers = <ActiveTimer>[
        for (final ActiveTimer timer in memory.timers)
          timer.timerId == timerId
              ? ActiveTimer(
                  timerId: timer.timerId,
                  name: timer.name,
                  duration: timer.duration,
                  pausedRemaining: timer.remainingAt(at),
                )
              : timer,
      ];
    },
    remove: (ActiveTimersQuery query, String timerId) async {
      final InMemoryActiveTimersQuery memory = query as InMemoryActiveTimersQuery;
      memory.timers = <ActiveTimer>[
        for (final ActiveTimer timer in memory.timers)
          if (timer.timerId != timerId) timer,
      ];
    },
    dispose: (ActiveTimersQuery query) => (query as InMemoryActiveTimersQuery).close(),
  );

  group('ActiveTimer', () {
    const Duration ten = Duration(minutes: 10);

    test('en marcha calcula lo que queda con la hora de fin', () {
      final ActiveTimer pasta = ActiveTimer(timerId: 'p', name: 'Pasta', duration: ten, endsAt: at.add(ten));

      expect(pasta.isPaused, isFalse);
      expect(pasta.remainingAt(at.add(const Duration(minutes: 4))), const Duration(minutes: 6));
      expect(pasta.isFinishedAt(at), isFalse);
      expect(pasta.isFinishedAt(at.add(ten)), isTrue);
      expect(pasta.remainingAt(at.add(const Duration(minutes: 12))), Duration.zero);
    });

    test('en pausa conserva lo que le queda y nunca termina', () {
      const ActiveTimer eggs =
          ActiveTimer(timerId: 'h', name: 'Huevos', duration: ten, pausedRemaining: Duration(minutes: 3));

      expect(eggs.isPaused, isTrue);
      expect(eggs.remainingAt(at.add(const Duration(hours: 5))), const Duration(minutes: 3));
      expect(eggs.isFinishedAt(at.add(const Duration(hours: 5))), isFalse);
    });

    test('se compara por valor', () {
      expect(
        ActiveTimer(timerId: 'p', name: 'Pasta', duration: ten, endsAt: at),
        ActiveTimer(timerId: 'p', name: 'Pasta', duration: ten, endsAt: at),
      );
      expect(ActiveTimer(timerId: 'p', name: 'Pasta', duration: ten, endsAt: at).toString(), contains('Pasta'));
    });
  });

  test('InMemoryActiveTimersQuery empieza con lo que se le pasa', () async {
    final ActiveTimer pasta = ActiveTimer(timerId: 'p', name: 'Pasta', duration: const Duration(minutes: 1), endsAt: at);
    final InMemoryActiveTimersQuery query = InMemoryActiveTimersQuery(timers: <ActiveTimer>[pasta]);

    expect(query.timers, <ActiveTimer>[pasta]);
    expect(await query.watchActiveTimers().first, <ActiveTimer>[pasta]);
    await query.close();
  });

  test('TimerFinished guarda sus datos y la hora en UTC', () {
    final TimerFinished finished = TimerFinished(timerId: 'p', name: 'Pasta', finishedAt: at.toLocal());

    expect(finished.timerId, 'p');
    expect(finished.name, 'Pasta');
    expect(finished.finishedAt, at);
    expect(finished.finishedAt.isUtc, isTrue);
  });
}
