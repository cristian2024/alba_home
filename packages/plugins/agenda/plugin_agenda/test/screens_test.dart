import 'package:agenda_domain/agenda_domain.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_agenda/plugin_agenda.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:time_format/testing.dart';

import 'helpers/harness.dart';

void main() {
  late Harness harness;
  final RepeatsWeekly wednesdayAndFriday = RepeatsWeekly(const <int>{
    DateTime.wednesday,
    DateTime.friday,
  });

  Future<GoRouter> open(
    WidgetTester tester,
    String route,
    List<AgendaItem> items, {
    DateTime? now,
    Size size = const Size(AppLayout.screenWidth, AppLayout.screenHeight),
    double topInset = 0,
  }) async {
    harness = Harness(now: now);
    addTearDown(harness.dispose);
    await harness.start(<AgendaEntry>[
      for (final AgendaItem item in items) entry(item),
    ]);
    return harness.pump(tester, route, size: size, topInset: topInset);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }

  Future<List<AgendaItem>> saved() async => <AgendaItem>[
    for (final AgendaEntry entry in await harness.repository.getEntries())
      entry.item,
  ];

  group('Lista', () {
    testWidgets('ordena lo pendiente y lo que viene por días', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.base, <AgendaItem>[
        reminder('Regar', hour: 9),
        reminder('Basura', repeat: wednesdayAndFriday),
        event('Médico'),
      ]);

      expect(find.text('1 pendiente'), findsOneWidget);
      expect(find.text('Sin hacer'), findsOneWidget);
      expect(find.text('Pendiente desde hoy'), findsOneWidget);
      expect(find.text('Hoy, miércoles 18'), findsOneWidget);
      expect(find.text('Miércoles y viernes'), findsOneWidget);
      expect(find.text('Hasta las 16:00 · avisa 1 h antes'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Médico')).dy,
        lessThan(tester.getTopLeft(find.text('Basura')).dy),
      );
    });

    testWidgets('«Hecho» deja la fila con «Deshacer», que lo devuelve', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.base, <AgendaItem>[
        reminder('Regar', hour: 9),
      ]);
      await tapLabel(tester, 'Hecho, Regar');
      expect(find.text('Hecho'), findsOneWidget);
      await tapLabel(tester, 'Deshacer, Regar');

      expect(find.text('Pendiente desde hoy'), findsOneWidget);
      expect(find.text('Deshacer'), findsNothing);
    });

    testWidgets('vacía invita a crear', (WidgetTester tester) async {
      await open(tester, AgendaRoutes.base, const <AgendaItem>[]);
      expect(find.text('Nada en la agenda'), findsOneWidget);
      await tapText(tester, 'Nuevo');
      expect(find.text('Guardar'), findsOneWidget);
    });
  });

  group('Crear', () {
    testWidgets('guardar sin nombre lo pide y después guarda', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.create, const <AgendaItem>[]);
      expect(find.text('Avisará hoy, en 26 min'), findsOneWidget);
      await tapText(tester, 'Guardar');
      await tapText(tester, 'Medicina');
      await tapText(tester, 'Listo');

      final AgendaItem item = (await saved()).single;
      expect(
        (item.name, item.kind, item.firstDay, item.time),
        ('Medicina', AgendaKind.reminder, november(18), AgendaTime(14, 0)),
      );
      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('cerrar sin nombre no guarda nada', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.create, const <AgendaItem>[]);
      await tapText(tester, 'Guardar');
      await tapLabel(tester, 'Cerrar sin cambiar el nombre');

      expect(await saved(), isEmpty);
      expect(find.text('Guardar'), findsOneWidget);
    });

    testWidgets('un evento de día entero que se repite cada año', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.create, const <AgendaItem>[]);
      await tapText(tester, 'Evento');
      await tapText(tester, 'Nombre');
      await tapText(tester, 'Cumpleaños');
      await tapText(tester, 'Listo');
      await tapText(tester, 'Todo el día');
      expect(find.text('Empieza'), findsNothing);
      await tapText(tester, 'Día');
      await tapText(tester, '20');
      await tapLabel(tester, 'Volver');
      await tapText(tester, 'Repetir');
      await tapText(tester, 'Cada año');
      expect(find.text('Cada 20 de noviembre'), findsOneWidget);
      await tapLabel(tester, 'Volver');
      expect(find.text('Avisará el viernes a las 9:00'), findsOneWidget);
      await tapText(tester, 'Guardar');

      final AgendaItem item = (await saved()).single;
      expect(
        (item.isAllDay, item.firstDay, item.repeat),
        (true, november(20), const RepeatsYearly()),
      );
    });

    testWidgets('una hora que ya pasó no se puede guardar', (
      WidgetTester tester,
    ) async {
      await open(tester, AgendaRoutes.create, const <AgendaItem>[]);
      await harness.goTo(local(14, 0, second: 1));
      await tester.pumpAndSettle();

      expect(find.text('Esa hora ya ha pasado'), findsOneWidget);
      expect(
        tester.widget<AppButton>(find.byType(AppButton)).onPressed,
        isNull,
      );
    });

    testWidgets('de noche ofrece sonar', (WidgetTester tester) async {
      await open(
        tester,
        AgendaRoutes.create,
        const <AgendaItem>[],
        now: local(22, 10),
      );
      expect(find.text('Saldrá en la pantalla, sin sonido'), findsOneWidget);
      await tapText(tester, 'Sonar también de noche');

      expect(find.text('Avisará hoy, en 50 min'), findsOneWidget);
    });

    testWidgets('salir con cambios pregunta', (WidgetTester tester) async {
      await open(tester, AgendaRoutes.create, const <AgendaItem>[]);
      await tapText(tester, 'Evento');
      await tapLabel(tester, 'Cerrar sin guardar');
      expect(find.text('¿Descartar los cambios?'), findsOneWidget);
      await tapText(tester, 'Seguir editando');
      await tapLabel(tester, 'Cerrar sin guardar');
      await tapText(tester, 'Descartar');

      expect(find.text('inicio'), findsOneWidget);
      expect(await saved(), isEmpty);
    });
  });

  group('Editar una serie', () {
    final AgendaItem trash = reminder('Basura', repeat: wednesdayAndFriday);
    final String route = AgendaRoutes.editOf('Basura', november(18));

    Future<void> rename(WidgetTester tester) async {
      await tapText(tester, 'Nombre');
      await tapText(tester, 'Medicina');
      await tapText(tester, 'Listo');
      await tapText(tester, 'Guardar');
    }

    testWidgets('solo ese día lo separa', (WidgetTester tester) async {
      await open(tester, route, <AgendaItem>[trash]);
      await rename(tester);
      expect(
        find.text('Basura se repite los miércoles y los viernes.'),
        findsOneWidget,
      );
      await tapText(tester, 'Solo el miércoles 18');

      final List<AgendaItem> items = await saved();
      expect(
        items.map((AgendaItem item) => item.name),
        unorderedEquals(<String>['Basura', 'Medicina']),
      );
      expect(
        items
            .firstWhere((AgendaItem item) => item.name == 'Basura')
            .skippedDays,
        <DateTime>{november(18)},
      );
    });

    testWidgets('toda la serie', (WidgetTester tester) async {
      await open(tester, route, <AgendaItem>[trash]);
      await rename(tester);
      await tapText(tester, 'Toda la serie');

      final AgendaItem item = (await saved()).single;
      expect((item.name, item.repeat), ('Medicina', wednesdayAndFriday));
      expect(item.skippedDays, isEmpty);
    });

    testWidgets('cerrar la pregunta no cambia nada', (
      WidgetTester tester,
    ) async {
      await open(tester, route, <AgendaItem>[trash]);
      await rename(tester);
      await tapLabel(tester, 'Volver');

      expect((await saved()).single, trash);
      expect(find.text('Guardar'), findsOneWidget);
    });

    testWidgets('borrar solo ese día', (WidgetTester tester) async {
      await open(tester, route, <AgendaItem>[trash]);
      await tapText(tester, 'Borrar recordatorio');
      await tapText(tester, 'Solo el miércoles 18');

      expect((await saved()).single.skippedDays, <DateTime>{november(18)});
      expect(harness.board.list.days.single.day, november(20));
    });

    testWidgets('sin cambios no pregunta', (WidgetTester tester) async {
      await open(tester, route, <AgendaItem>[trash]);
      await tapText(tester, 'Guardar');
      expect(find.text('inicio'), findsOneWidget);
    });
  });

  testWidgets('borrar algo que no se repite no pregunta', (
    WidgetTester tester,
  ) async {
    await open(tester, AgendaRoutes.editOf('Regar', november(18)), <AgendaItem>[
      reminder('Regar'),
    ]);
    await tapText(tester, 'Borrar recordatorio');

    expect(await saved(), isEmpty);
    expect(harness.board.recent, hasLength(1));
  });

  testWidgets('editar algo que ya no existe vuelve', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      AgendaRoutes.editOf('nada', november(18)),
      const <AgendaItem>[],
    );
    expect(find.text('inicio'), findsOneWidget);
  });

  group('Aviso', () {
    Future<void> openAlert(
      WidgetTester tester,
      AgendaItem item,
      DateTime at,
    ) async {
      final GoRouter router = await open(tester, '/', <AgendaItem>[
        item,
      ], now: at.subtract(const Duration(seconds: 1)));
      await harness.goTo(at);
      router.push(AgendaRoutes.alert).ignore();
      await tester.pumpAndSettle();
    }

    testWidgets('«Hecho» lo marca y cierra', (WidgetTester tester) async {
      await openAlert(tester, reminder('Basura'), local(20, 0));
      expect(find.text('Recordatorio de las 20:00'), findsOneWidget);
      await tapText(tester, 'Hecho');

      expect(find.text('inicio'), findsOneWidget);
      expect(harness.board.list.isEmpty, isTrue);
    });

    testWidgets('posponer enseña las horas y cierra', (
      WidgetTester tester,
    ) async {
      await openAlert(tester, reminder('Basura'), local(20, 0));
      await tapText(tester, 'Posponer');
      expect(find.text('20:10'), findsOneWidget);
      expect(find.text('21:00'), findsOneWidget);
      await tapLabel(tester, 'Volver al aviso');
      expect(find.text('Recordatorio de las 20:00'), findsOneWidget);
      await tapText(tester, 'Posponer');
      await tapText(tester, 'En 1 h');

      expect(find.text('inicio'), findsOneWidget);
      expect(
        (await harness.repository.getEntry('Basura'))!.snoozedUntil,
        local(21, 0),
      );
    });

    testWidgets('un evento al empezar ya no ofrece «Recordar al empezar»', (
      WidgetTester tester,
    ) async {
      await openAlert(
        tester,
        event('Cena', alert: AgendaAlert.atStart),
        local(15, 0),
      );
      expect(find.text('Empieza ahora · de 15:00 a 16:00'), findsOneWidget);
      expect(find.text('Recordar al empezar'), findsNothing);
      await tapText(tester, 'Entendido');
      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('se cierra sola al minuto', (WidgetTester tester) async {
      await openAlert(tester, reminder('Basura'), local(20, 0));
      await harness.goTo(local(20, 1));
      await tester.pumpAndSettle();
      expect(find.text('inicio'), findsOneWidget);
    });
  });

  group('Reloj y Ajustes', () {
    Future<List<(String, String?)>> blocks() async => <(String, String?)>[
      for (final AmbientStatus status
          in await harness.plugin.watchStatuses().first)
        (status.label, status.detail),
    ];

    Future<void> start(List<AgendaItem> items, DateTime now) async {
      harness = Harness(now: now);
      addTearDown(harness.dispose);
      await harness.start(<AgendaEntry>[
        for (final AgendaItem item in items) entry(item),
      ]);
    }

    final AgendaItem allDay = AgendaItem.allDay(
      id: 'fiesta',
      name: 'Fiesta',
      firstDay: november(18),
    );

    test('lo pendiente y lo próximo de hoy', () async {
      await start(<AgendaItem>[
        reminder('Regar', hour: 9),
        event('Médico'),
        allDay,
      ], local(13, 34));
      expect(await blocks(), <(String, String?)>[
        ('9:00', 'Regar'),
        ('15:00', 'Médico'),
      ]);
    });

    test(
      'varios pendientes se cuentan; lo de día entero, solo si no queda nada con hora',
      () async {
        await start(<AgendaItem>[
          reminder('Regar', hour: 9),
          reminder('Pan', hour: 10),
          allDay,
        ], local(13, 34));
        expect(await blocks(), <(String, String?)>[
          ('2', 'Pendientes'),
          ('Hoy', 'Fiesta'),
        ]);
      },
    );

    test('lo de mañana no sale', () async {
      await start(<AgendaItem>[reminder('Regar', day: 19)], local(13, 34));
      expect(await blocks(), isEmpty);
    });

    test(
      'de noche solo sale lo de esa noche, también tras la medianoche',
      () async {
        await start(<AgendaItem>[
          reminder('Regar', hour: 9),
          reminder('Medicina', day: 19, hour: 2),
          reminder('Pan', day: 19, hour: 8),
        ], local(23, 30));
        expect(await blocks(), <(String, String?)>[('2:00', 'Medicina')]);
      },
    );

    test('publica el aviso con su pantalla y responde a su acción', () async {
      await start(<AgendaItem>[reminder('Basura')], local(19, 59));
      expect(await harness.plugin.watchAlerts().first, isEmpty);
      await harness.goTo(local(20, 0));
      final AmbientAlert alert =
          (await harness.plugin.watchAlerts().first).single;
      expect(
        (alert.route, alert.title, alert.priority),
        (AgendaRoutes.alert, 'Basura', 4),
      );

      await harness.plugin.onAction(alert.id, alert.actions.single.id);
      await harness.settle();
      expect(await harness.plugin.watchAlerts().first, isEmpty);
    });

    test('resumen de Ajustes', () async {
      await start(<AgendaItem>[event('Médico')], local(13, 34));
      final SettingsSummaryQuery query = harness.locator
          .get<SettingsSummaryQuery>(instanceName: AgendaRoutes.base);
      expect(
        (await query.watchSettingsSummary().first).text,
        '1 para hoy · próximo a las 15:00',
      );
    });
  });

  testWidgets('en inglés y con la barra de estado del Huawei nada se desborda', (
    WidgetTester tester,
  ) async {
    const Size phone = Size(857, 411);
    const String longName =
        'Llevar los papeles del coche al taller y recoger el paquete de la vecina';
    addTearDown(() => harness.localization.setLanguage('es'));
    await open(tester, '/', <AgendaItem>[
      reminder(longName, hour: 9),
    ], now: local(22, 10));
    harness.localization.setLanguage('en');
    final GoRouter router = await harness.pump(
      tester,
      AgendaRoutes.create,
      size: phone,
      topInset: 24,
    );
    expect(find.text('Also ring at night'), findsOneWidget);
    await tapText(tester, 'Event');
    for (final String field in <String>['Starts', 'Day', 'Repeat', 'Alert']) {
      await tapText(tester, field);
      await tapLabel(tester, 'Back');
    }
    for (final String route in <String>[
      AgendaRoutes.base,
      AgendaRoutes.editOf(longName, november(18)),
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  group('con 12 horas', () {
    testWidgets('la fila, las ruedas y «Borrar» junto al selector', (
      WidgetTester tester,
    ) async {
      useHours12();
      final Harness harness = Harness();
      addTearDown(harness.dispose);
      await harness.start(<AgendaEntry>[entry(reminder('Basura'))]);
      await harness.pump(tester, AgendaRoutes.base);
      expect(find.text('8:00'), findsOneWidget);
      expect(find.text('p. m.'), findsOneWidget);

      await tester.tap(find.text('Basura'));
      await tester.pumpAndSettle();
      expect(find.text('Borrar'), findsOneWidget);
      expect(find.bySemanticsLabel('Borrar recordatorio'), findsOneWidget);
      await tester.tap(find.text('a. m.'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppTimeWheels>(find.byType(AppTimeWheels)).hour, 8);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'nuevo: la nota va al lado del selector; el evento, sus horas',
      (WidgetTester tester) async {
        useHours12();
        final Harness harness = Harness();
        addTearDown(harness.dispose);
        await harness.start();
        await harness.pump(tester, AgendaRoutes.create);
        expect(
          tester.getTopLeft(find.textContaining('Avisará')).dx,
          greaterThan(
            tester.getTopRight(find.byType(AppSegmentedControl).last).dx,
          ),
        );

        await tester.tap(find.text('Evento'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<AppTimeField>(find.byType(AppTimeField))
              .every((AppTimeField field) => field.period != null),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
