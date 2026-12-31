import 'package:agenda_domain/agenda_domain.dart';
import 'package:agenda_domain/testing.dart';
import 'package:test/test.dart';
import 'package:wall_clock/wall_clock.dart';

const WallClock bogota = FixedOffsetWallClock(Duration(hours: -5));

/// Un día de calendario. El 18 de noviembre de 2026 es miércoles.
DateTime day(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

/// El instante de esa hora en Bogotá.
DateTime at(int month, int day, int hour, [int minute = 0, int year = 2026]) =>
    bogota.localToUtc(year, month, day, hour, minute);

final DateTime wednesday = day(11, 18);
final DateTime morning = at(11, 18, 8);

AgendaItem trashItem({
  AgendaRepeat repeat = const NeverRepeats(),
  String name = 'Sacar la basura',
  int hour = 20,
}) => AgendaItem.reminder(
  id: 'basura',
  name: name,
  firstDay: wednesday,
  time: AgendaTime(hour, 0),
  repeat: repeat,
);

AgendaEntry trash({AgendaRepeat repeat = const NeverRepeats()}) => AgendaEntry(
  item: trashItem(repeat: repeat),
  scheduledFrom: morning,
);

AgendaEntry doctor({
  AgendaAlert alert = AgendaAlert.oneHour,
  AgendaRepeat repeat = const NeverRepeats(),
  int start = 15,
  int end = 16,
}) => AgendaEntry(
  item: AgendaItem.event(
    id: 'cita',
    name: 'Cita médica',
    firstDay: day(11, 20),
    time: AgendaTime(start, 0),
    endTime: AgendaTime(end, 0),
    alert: alert,
    repeat: repeat,
  ),
  scheduledFrom: morning,
);

AgendaEntry birthday({AgendaAlert alert = AgendaAlert.atStart}) => AgendaEntry(
  item: AgendaItem.allDay(
    id: 'cumple',
    name: 'Cumpleaños de Ana',
    firstDay: day(11, 19),
    alert: alert,
    repeat: const RepeatsYearly(),
  ),
  scheduledFrom: morning,
);

final AgendaRepeat wednesdaysAndFridays = RepeatsWeekly(const <int>{
  DateTime.wednesday,
  DateTime.friday,
});

void main() {
  agendaRepositoryContract(
    'InMemoryAgendaRepository',
    create: () async => InMemoryAgendaRepository(),
    dispose: (AgendaRepository repository) =>
        (repository as InMemoryAgendaRepository).close(),
  );

  group('AgendaRepeat', () {
    test('no se repite: solo el primer día, también años después', () {
      const AgendaRepeat never = NeverRepeats();
      expect(never.onOrAfter(day(11, 1), firstDay: wednesday), wednesday);
      expect(never.onOrAfter(day(11, 19), firstDay: wednesday), isNull);
      expect(never.onOrBefore(day(3, 1, 2029), firstDay: wednesday), wednesday);
      expect(never.onOrBefore(day(11, 17), firstDay: wednesday), isNull);
    });

    test('ciertos días: el primero desde el primer día', () {
      expect(
        wednesdaysAndFridays.onOrAfter(day(11, 19), firstDay: day(11, 19)),
        day(11, 20),
      );
      expect(
        wednesdaysAndFridays.onOrBefore(day(11, 24), firstDay: wednesday),
        day(11, 20),
      );
      expect(
        wednesdaysAndFridays.onOrBefore(day(11, 19), firstDay: day(11, 19)),
        isNull,
      );
    });

    test('cada mes el día 31: el último en los meses cortos', () {
      const AgendaRepeat monthly = RepeatsMonthly();
      final DateTime first = day(12, 31);
      expect(
        monthly.onOrAfter(day(1, 1, 2027), firstDay: first),
        day(1, 31, 2027),
      );
      expect(
        monthly.onOrAfter(day(2, 1, 2027), firstDay: first),
        day(2, 28, 2027),
      );
      expect(
        monthly.onOrAfter(day(3, 1, 2027), firstDay: first),
        day(3, 31, 2027),
      );
      expect(
        monthly.onOrAfter(day(4, 1, 2027), firstDay: first),
        day(4, 30, 2027),
      );
    });

    test('cada año el 29 de febrero: el 28 en los no bisiestos', () {
      const AgendaRepeat yearly = RepeatsYearly();
      final DateTime first = day(2, 29, 2028);
      expect(
        yearly.onOrAfter(day(3, 1, 2028), firstDay: first),
        day(2, 28, 2029),
      );
      expect(
        yearly.onOrAfter(day(3, 1, 2031), firstDay: first),
        day(2, 29, 2032),
      );
      expect(
        yearly.onOrBefore(day(2, 27, 2030), firstDay: first),
        day(2, 28, 2029),
      );
    });

    test('rechaza ningún día y días que no existen', () {
      expect(() => RepeatsWeekly(const <int>{}), throwsArgumentError);
      expect(() => RepeatsWeekly(const <int>{8}), throwsArgumentError);
    });
  });

  group('AgendaItem', () {
    test('rechaza lo que no vale', () {
      expect(() => trashItem(name: '  '), throwsArgumentError);
      expect(
        () => trashItem(name: 'a' * (AgendaItem.maxNameLength + 1)),
        throwsArgumentError,
      );
      expect(() => trashItem().copyWith(revision: 0), throwsArgumentError);
      expect(() => AgendaTime(24, 0), throwsArgumentError);
      expect(() => AgendaTime(0, 60), throwsArgumentError);
      expect(
        () => AgendaItem.allDay(
          id: 'x',
          name: 'x',
          firstDay: DateTime.utc(2026, 11, 18, 5),
        ),
        throwsArgumentError,
      );
      expect(
        () => AgendaEntry(item: trashItem(), scheduledFrom: DateTime(2026)),
        throwsArgumentError,
      );
      expect(
        () => AgendaEntry(
          item: trashItem(),
          scheduledFrom: morning,
          snoozedDay: wednesday,
        ),
        throwsArgumentError,
      );
    });

    test('nace con su propio id como origen', () {
      expect(trashItem().originId, 'basura');
      expect(AgendaTime.fromMinutes(1205), AgendaTime(20, 5));
    });
  });

  group('AgendaOccurrence', () {
    AgendaOccurrence of(AgendaEntry entry) =>
        AgendaOccurrence.on(entry.item.firstDay, entry.item, bogota);

    test('un evento avisa con su antelación', () {
      expect(of(doctor()).startsAt, at(11, 20, 15));
      expect(of(doctor()).endsAt, at(11, 20, 16));
      expect(of(doctor()).alertAt, at(11, 20, 14));
      expect(
        of(doctor(alert: AgendaAlert.tenMinutes)).alertAt,
        at(11, 20, 14, 50),
      );
      expect(of(doctor(alert: AgendaAlert.oneDay)).alertAt, at(11, 19, 15));
      expect(of(doctor(alert: AgendaAlert.none)).alertAt, isNull);
    });

    test('si termina antes de empezar, acaba al día siguiente', () {
      expect(of(doctor(start: 22, end: 1)).endsAt, at(11, 21, 1));
      expect(of(doctor(start: 15, end: 15)).endsAt, at(11, 20, 15));
    });

    test('el de día entero avisa a las 9:00 de ese día o del anterior', () {
      expect(of(birthday()).startsAt, at(11, 19, 0));
      expect(of(birthday()).endsAt, at(11, 20, 0));
      expect(of(birthday()).alertAt, at(11, 19, 9));
      expect(of(birthday(alert: AgendaAlert.oneHour)).alertAt, at(11, 19, 9));
      expect(of(birthday(alert: AgendaAlert.oneDay)).alertAt, at(11, 18, 9));
    });
  });

  group('Recordatorio', () {
    test(
      'avisa a su hora, otra vez a los 10 minutos y se calla, pendiente',
      () {
        final AgendaEntry entry = trash();
        final DateTime eight = at(11, 18, 20);

        expect(entry.pending(morning, bogota), isNull);
        expect(entry.nextRing(morning, bogota)!.at, eight);
        expect(entry.nextRing(morning, bogota)!.isRepeated, isFalse);

        expect(entry.pending(eight, bogota)!.day, wednesday);
        expect(entry.nextRing(eight, bogota)!.at, at(11, 18, 20, 10));
        expect(entry.nextRing(eight, bogota)!.isRepeated, isTrue);

        expect(entry.nextRing(at(11, 18, 20, 10), bogota), isNull);
        expect(entry.pending(at(12, 25, 12), bogota)!.day, wednesday);
        expect(entry.isOver(at(12, 25, 12), bogota), isFalse);
      },
    );

    test('hecho: ni pendiente ni más avisos, y se puede borrar', () {
      final AgendaEntry entry = trash().done(wednesday);
      final DateTime later = at(11, 18, 20, 5);

      expect(entry.pending(later, bogota), isNull);
      expect(entry.nextRing(later, bogota), isNull);
      expect(entry.isOver(later, bogota), isTrue);
    });

    test('hecho antes de su hora: ese día ya no avisa y la serie sigue', () {
      final AgendaEntry entry = trash(
        repeat: wednesdaysAndFridays,
      ).done(wednesday);

      expect(entry.nextRing(morning, bogota)!.at, at(11, 20, 20));
      expect(entry.next(morning, bogota)!.day, day(11, 20));
      expect(entry.pending(at(11, 18, 21), bogota), isNull);
      expect(entry.done(day(11, 11)).doneThrough, wednesday);
    });

    test('en una serie, el nuevo sustituye al pendiente anterior', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);

      expect(entry.pending(at(11, 20, 19), bogota)!.day, wednesday);
      expect(entry.pending(at(11, 20, 20), bogota)!.day, day(11, 20));
      expect(entry.done(day(11, 20)).pending(at(11, 20, 21), bogota), isNull);
    });

    test('creado con una hora que ya pasó no nace pendiente', () {
      final AgendaEntry entry = AgendaEntry(
        item: trashItem(repeat: const RepeatsDaily()),
        scheduledFrom: at(11, 18, 21),
      );
      expect(entry.pending(at(11, 18, 21), bogota), isNull);
      expect(entry.nextRing(at(11, 18, 21), bogota)!.at, at(11, 19, 20));
    });

    test('posponer avisa entonces, insiste una vez y no mueve la serie', () {
      final DateTime now = at(11, 18, 20, 1);
      final AgendaEntry series = trash(repeat: const RepeatsDaily());
      final DateTime until = AgendaSnooze.oneHour.until(
        series.item,
        now,
        bogota,
      );
      final AgendaEntry entry = series.snoozed(wednesday, until: until);

      expect(until, at(11, 18, 21, 1));
      expect(entry.nextRing(now, bogota)!.at, until);
      expect(entry.nextRing(now, bogota)!.isRepeated, isFalse);
      expect(entry.pendingSnoozedUntil(now, bogota), until);
      expect(entry.nextRing(until, bogota)!.at, at(11, 18, 21, 11));
      expect(entry.nextRing(until, bogota)!.isRepeated, isTrue);
      expect(entry.pendingSnoozedUntil(until, bogota), isNull);
      expect(entry.nextRing(at(11, 18, 21, 11), bogota)!.at, at(11, 19, 20));
      // Pasada la siguiente vez, lo pospuesto ya no cuenta.
      expect(entry.nextRing(at(11, 19, 20), bogota)!.at, at(11, 19, 20, 10));
    });

    test(
      'posponer a mañana usa la hora del recordatorio; 10 min, la de ahora',
      () {
        final DateTime now = at(11, 18, 20, 7);
        expect(
          AgendaSnooze.tomorrow.until(trashItem(), now, bogota),
          at(11, 19, 20),
        );
        expect(
          AgendaSnooze.tenMinutes.until(trashItem(), now, bogota),
          at(11, 18, 20, 17),
        );
        expect(
          AgendaSnooze.tomorrow.until(birthday().item, now, bogota),
          at(11, 19, 9),
        );
      },
    );
  });

  group('Evento', () {
    test('avisa una vez y pasa solo, sin quedar pendiente', () {
      final AgendaEntry entry = doctor();

      expect(entry.nextRing(morning, bogota)!.at, at(11, 20, 14));
      expect(entry.nextRing(at(11, 20, 14), bogota), isNull);
      expect(entry.next(at(11, 20, 15, 30), bogota)!.day, day(11, 20));
      expect(entry.isOver(at(11, 20, 15, 30), bogota), isFalse);
      expect(entry.pending(at(11, 20, 17), bogota), isNull);
      expect(entry.isOver(at(11, 20, 16), bogota), isTrue);
    });

    test('«Recordar al empezar» avisa otra vez al empezar', () {
      final DateTime now = at(11, 20, 14);
      final AgendaOccurrence occurrence = doctor().next(now, bogota)!;
      final AgendaEntry entry = doctor().snoozed(
        occurrence.day,
        until: occurrence.startAlertAt,
      );

      expect(entry.nextRing(now, bogota)!.at, at(11, 20, 15));
      expect(entry.nextRing(at(11, 20, 15), bogota), isNull);
      expect(entry.pendingSnoozedUntil(now, bogota), isNull);
    });

    test('sin aviso no avisa', () {
      expect(doctor(alert: AgendaAlert.none).nextRing(morning, bogota), isNull);
    });

    test('justo pasada la medianoche avisa la noche anterior', () {
      final AgendaEntry entry = doctor(start: 0, end: 1);
      expect(entry.nextRing(at(11, 19, 22), bogota)!.at, at(11, 19, 23));
    });

    test(
      'el que acaba mañana sigue siendo el próximo después de medianoche',
      () {
        final AgendaEntry entry = doctor(start: 22, end: 1);
        expect(entry.next(at(11, 21, 0, 30), bogota)!.day, day(11, 20));
      },
    );
  });

  group('AgendaChanges', () {
    final DateTime now = at(11, 18, 20, 5);

    List<AgendaEntry> changeAll(AgendaEntry entry, AgendaItem item) =>
        AgendaChanges.all(
          entry,
          item,
          detachedId: 'suelto',
          now: now,
          wallClock: bogota,
        );

    test('cambiar solo el nombre conserva lo pendiente y sube la versión', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);
      final AgendaEntry changed = changeAll(
        entry,
        trashItem(repeat: wednesdaysAndFridays, name: 'Reciclaje'),
      ).single;

      expect(changed.item.name, 'Reciclaje');
      expect(changed.item.revision, 2);
      expect(changed.pending(now, bogota)!.day, wednesday);
    });

    test(
      'mover la serie deja suelto lo pendiente y no revive los días borrados',
      () {
        final AgendaEntry entry = AgendaChanges.withoutDay(
          trash(repeat: wednesdaysAndFridays),
          day(11, 20),
          now: now,
          wallClock: bogota,
        );
        final List<AgendaEntry> changed = changeAll(
          entry,
          trashItem(repeat: wednesdaysAndFridays, hour: 19),
        );

        expect(changed, hasLength(2));
        expect(changed.first.pending(now, bogota), isNull);
        expect(changed.first.next(now, bogota)!.startsAt, at(11, 25, 19));
        expect(changed.last.item.id, 'suelto');
        expect(changed.last.item.isRepeating, isFalse);
        expect(changed.last.pending(now, bogota)!.startsAt, at(11, 18, 20));
      },
    );

    test('mover algo pendiente que no se repite lo mueve, sin duplicarlo', () {
      final List<AgendaEntry> changed = changeAll(trash(), trashItem(hour: 21));

      expect(changed.single.pending(now, bogota), isNull);
      expect(changed.single.nextRing(now, bogota)!.at, at(11, 18, 21));
    });

    test('cambiar un solo día lo separa de la serie', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);
      final AgendaItem friday = AgendaItem.reminder(
        id: 'viernes',
        name: 'Sacar la basura',
        firstDay: day(11, 20),
        time: AgendaTime(18, 0),
      );
      final List<AgendaEntry> changed = AgendaChanges.onlyDay(
        entry,
        day(11, 20),
        friday,
        now: now,
        wallClock: bogota,
      );

      expect(changed.first.next(now, bogota)!.day, day(11, 25));
      expect(changed.first.pending(at(11, 20, 21), bogota)!.day, wednesday);
      expect(changed.last.nextRing(now, bogota)!.at, at(11, 20, 18));
    });

    test('cambiar solo el nombre del día pendiente lo deja pendiente', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);
      final AgendaItem renamed = AgendaItem.reminder(
        id: 'hoy',
        name: 'Sacar el vidrio',
        firstDay: wednesday,
        time: AgendaTime(20, 0),
      );
      final List<AgendaEntry> changed = AgendaChanges.onlyDay(
        entry,
        wednesday,
        renamed,
        now: now,
        wallClock: bogota,
      );

      expect(changed.first.pending(now, bogota), isNull);
      expect(changed.last.pending(now, bogota)!.item.name, 'Sacar el vidrio');
    });

    test('borrar el día pendiente no hace reaparecer uno anterior', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);
      final DateTime friday = at(11, 20, 20, 5);
      final AgendaEntry changed = AgendaChanges.withoutDay(
        entry,
        day(11, 20),
        now: friday,
        wallClock: bogota,
      );

      expect(entry.pending(friday, bogota)!.day, day(11, 20));
      expect(changed.pending(friday, bogota), isNull);
    });

    test('borrar el día pospuesto le quita el aviso, también en un evento', () {
      final DateTime friday = at(11, 20, 14);
      final AgendaEntry entry = doctor(
        repeat: wednesdaysAndFridays,
      ).snoozed(day(11, 20), until: at(11, 20, 15));
      final AgendaEntry changed = AgendaChanges.withoutDay(
        entry,
        day(11, 20),
        now: friday,
        wallClock: bogota,
      );

      expect(entry.nextRing(friday, bogota)!.at, at(11, 20, 15));
      expect(changed.nextRing(friday, bogota)!.at, at(11, 25, 14));
    });

    test('rechaza un cambio con el id equivocado', () {
      final AgendaEntry entry = trash(repeat: wednesdaysAndFridays);
      expect(() => changeAll(entry, doctor().item), throwsArgumentError);
      expect(
        () => AgendaChanges.onlyDay(
          entry,
          wednesday,
          trashItem(),
          now: now,
          wallClock: bogota,
        ),
        throwsArgumentError,
      );
    });
  });

  group('AgendaList', () {
    test(
      'lo pendiente primero y lo demás por días, con el día entero delante',
      () {
        final AgendaEntry late = AgendaEntry(
          item: AgendaItem.reminder(
            id: 'dentista',
            name: 'Llamar',
            firstDay: day(11, 19),
            time: AgendaTime(12, 0),
          ),
          scheduledFrom: morning,
        );
        final AgendaList list = AgendaList.of(
          <AgendaEntry>[
            doctor(),
            late,
            trash(repeat: wednesdaysAndFridays),
            birthday(),
          ],
          now: at(11, 18, 20, 5),
          wallClock: bogota,
        );

        expect(list.pending.map((AgendaOccurrence o) => o.item.id), <String>[
          'basura',
        ]);
        expect(list.days.map((AgendaDay d) => d.day), <DateTime>[
          day(11, 19),
          day(11, 20),
        ]);
        expect(
          list.days.first.occurrences.map((AgendaOccurrence o) => o.item.id),
          <String>['cumple', 'dentista'],
        );
        expect(
          list.days.last.occurrences.map((AgendaOccurrence o) => o.item.id),
          <String>['cita', 'basura'],
        );
        expect(list.isEmpty, isFalse);
      },
    );

    test('el evento que empezó ayer sale en lo de hoy', () {
      final AgendaList list = AgendaList.of(
        <AgendaEntry>[doctor(start: 22, end: 1)],
        now: at(11, 21, 0, 30),
        wallClock: bogota,
      );
      expect(list.days.single.day, day(11, 21));
    });

    test('lo que ya acabó no sale', () {
      final AgendaList list = AgendaList.of(
        <AgendaEntry>[doctor()],
        now: at(11, 21, 9),
        wallClock: bogota,
      );
      expect(list.isEmpty, isTrue);
    });
  });

  group('AgendaSnapshot', () {
    test('ir y volver no pierde nada y guarda el origen', () {
      final List<AgendaItem> items = <AgendaItem>[
        trashItem(
          repeat: wednesdaysAndFridays,
        ).copyWith(revision: 4, skippedDays: <DateTime>{day(12, 25)}),
        doctor(repeat: const RepeatsMonthly()).item,
        birthday(alert: AgendaAlert.none).item,
        AgendaItem.reminder(
          id: 'medicina',
          name: 'Medicina «azul» 💊',
          firstDay: wednesday,
          time: AgendaTime(23, 0),
          repeat: const RepeatsDaily(),
          soundsAtNight: true,
        ),
      ];
      for (final AgendaItem item in items) {
        final AgendaItem copy = AgendaSnapshot.decode(
          AgendaSnapshot.encode(item),
          id: 'copia',
        );
        expect(copy, item.copyWith(id: 'copia'));
        expect(copy.originId, item.id);
      }
    });

    test('el formato no cambia sin querer: lo leen otras apps', () {
      expect(
        AgendaSnapshot.encode(doctor().item),
        '{"v":1,"origin":"cita","rev":1,"kind":"event","name":"Cita médica","day":"2026-11-20","time":"15:00",'
        '"end":"16:00","alert":"oneHour"}',
      );
      expect(
        AgendaSnapshot.encode(trashItem(repeat: wednesdaysAndFridays)),
        '{"v":1,"origin":"basura","rev":1,"kind":"reminder","name":"Sacar la basura","day":"2026-11-18",'
        '"time":"20:00","repeat":[3,5]}',
      );
    });

    test('una versión más nueva se distingue de una copia dañada', () {
      expect(
        () => AgendaSnapshot.decode('{"v":2}', id: 'x'),
        throwsA(
          isA<NewerAgendaSnapshotException>().having(
            (NewerAgendaSnapshotException e) => e.version,
            'v',
            2,
          ),
        ),
      );
    });

    test('rechaza lo que no entiende', () {
      final String good = AgendaSnapshot.encode(doctor().item);
      final List<String> broken = <String>[
        'https://example.com',
        '[]',
        '{}',
        '{"v":0}',
        '{"v":1}',
        good.replaceFirst('15:00', '25:00'),
        good.replaceFirst('15:00', '3 pm'),
        good.replaceFirst('2026-11-20', '2026-02-31'),
        good.replaceFirst('Cita médica', ''),
        good.replaceFirst('"event"', '"viaje"'),
        good.replaceFirst('"oneHour"', '"oneWeek"'),
        good.replaceFirst('"rev":1', '"rev":"1"'),
        good.replaceFirst(',"end":"16:00"', ''),
        good.replaceFirst('"alert"', '"repeat":"hourly","alert"'),
        good.replaceFirst('"alert"', '"repeat":[9],"alert"'),
        AgendaSnapshot.encode(trashItem()).replaceFirst(',"time":"20:00"', ''),
      ];
      for (final String text in broken) {
        expect(
          () => AgendaSnapshot.decode(text, id: 'x'),
          throwsA(isA<InvalidAgendaSnapshotException>()),
          reason: text,
        );
      }
    });
  });
}
