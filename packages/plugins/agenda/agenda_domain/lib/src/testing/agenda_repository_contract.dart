import 'package:async/async.dart';
import 'package:test/test.dart';

import '../agenda_entry.dart';
import '../agenda_item.dart';
import '../agenda_repeat.dart';
import '../agenda_repository.dart';
import '../agenda_time.dart';

/// Tests de contrato de [AgendaRepository]. Toda implementación debe pasarlos.
///
/// [create] devuelve un repositorio vacío para cada test; [dispose], si se da,
/// lo libera al terminar.
void agendaRepositoryContract(
  String implementation, {
  required Future<AgendaRepository> Function() create,
  Future<void> Function(AgendaRepository repository)? dispose,
}) {
  group('AgendaRepository ($implementation)', () {
    late AgendaRepository repository;

    final DateTime now = DateTime.utc(2026, 11, 18, 18, 34, 5, 250);
    final DateTime wednesday = DateTime.utc(2026, 11, 18);
    final AgendaEntry trash = AgendaEntry(
      item: AgendaItem.reminder(
        id: '3a7f1c2e-9b4d-4e6a-8f0c-1d2e3f4a5b6c',
        name: 'Sacar la basura',
        firstDay: wednesday,
        time: AgendaTime(20, 0),
        repeat: RepeatsWeekly(const <int>{DateTime.wednesday, DateTime.friday}),
        soundsAtNight: true,
        revision: 3,
        skippedDays: <DateTime>{
          DateTime.utc(2026, 12, 25),
          DateTime.utc(2026, 11, 27),
        },
      ),
      scheduledFrom: now,
      doneThrough: wednesday,
      snoozedDay: DateTime.utc(2026, 11, 20),
      snoozedUntil: now.add(const Duration(days: 2)),
    );
    final AgendaEntry doctor = AgendaEntry(
      item: AgendaItem.event(
        id: '6f1c9a52-6d0e-4b8e-9c55-0f8f4a1e2b31',
        originId: 'b8d2a5e4-1f3c-4a7b-9e0d-2c6f8a1b3d55',
        name: 'Cita médica',
        firstDay: DateTime.utc(2026, 11, 20),
        time: AgendaTime(0, 0),
        endTime: AgendaTime(16, 5),
        alert: AgendaAlert.none,
      ),
      scheduledFrom: now,
    );
    final AgendaEntry birthday = AgendaEntry(
      item: AgendaItem.allDay(
        id: '9c8b7a6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d',
        name: 'Cumpleaños de Ana',
        firstDay: DateTime.utc(2026, 11, 19),
        repeat: const RepeatsYearly(),
        alert: AgendaAlert.oneDay,
      ),
      scheduledFrom: now,
    );

    setUp(() async => repository = await create());
    tearDown(() async => dispose?.call(repository));

    test('empieza vacío', () async {
      expect(await repository.getEntries(), isEmpty);
      expect(await repository.watchEntries().first, isEmpty);
      expect(await repository.getEntry(trash.item.id), isNull);
    });

    test('guarda todos los datos y los devuelve por id', () async {
      await repository.saveEntries(<AgendaEntry>[birthday, trash, doctor]);

      expect(await repository.getEntries(), <AgendaEntry>[
        trash,
        doctor,
        birthday,
      ]);
      expect(await repository.getEntry(trash.item.id), trash);
      expect(await repository.getEntry(doctor.item.id), doctor);
      expect(await repository.getEntry(birthday.item.id), birthday);
    });

    test('guarda cada tipo de repetición y cada antelación', () async {
      final List<AgendaRepeat> repeats = <AgendaRepeat>[
        const NeverRepeats(),
        const RepeatsDaily(),
        RepeatsWeekly(const <int>{DateTime.monday, DateTime.sunday}),
        const RepeatsMonthly(),
        const RepeatsYearly(),
      ];
      for (final AgendaRepeat repeat in repeats) {
        for (final AgendaAlert alert in AgendaAlert.values) {
          final AgendaEntry entry = AgendaEntry(
            item: AgendaItem.allDay(
              id: birthday.item.id,
              name: 'Prueba',
              firstDay: wednesday,
              repeat: repeat,
              alert: alert,
            ),
            scheduledFrom: now,
          );
          await repository.saveEntries(<AgendaEntry>[entry]);
          expect(await repository.getEntry(birthday.item.id), entry);
        }
      }
    });

    test(
      'guardar con el mismo id sustituye, también lo que vuelve a null',
      () async {
        await repository.saveEntries(<AgendaEntry>[trash]);
        final AgendaEntry clean = AgendaEntry(
          item: trash.item,
          scheduledFrom: now,
        );
        await repository.saveEntries(<AgendaEntry>[clean]);

        expect(await repository.getEntries(), <AgendaEntry>[clean]);
      },
    );

    test('borrar lo quita y no falla con un id desconocido', () async {
      await repository.saveEntries(<AgendaEntry>[trash, doctor]);

      await repository.deleteEntry(trash.item.id);
      await repository.deleteEntry('desconocido');

      expect(await repository.getEntries(), <AgendaEntry>[doctor]);
    });

    test(
      'watchEntries emite cada cambio, con lo guardado a la vez en una sola emisión',
      () async {
        final StreamQueue<List<AgendaEntry>> entries =
            StreamQueue<List<AgendaEntry>>(repository.watchEntries());
        expect(await entries.next, isEmpty);

        await repository.saveEntries(<AgendaEntry>[trash, doctor]);
        expect(await entries.next, <AgendaEntry>[trash, doctor]);
        await repository.deleteEntry(doctor.item.id);
        await expectLater(entries, emitsThrough(<AgendaEntry>[trash]));

        await entries.cancel();
      },
    );
  });
}
