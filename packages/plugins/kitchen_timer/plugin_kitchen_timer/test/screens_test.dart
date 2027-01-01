import 'dart:async';

import 'package:core_alarm_scheduler/core_alarm_scheduler.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_kitchen_timer/src/i18n/strings.g.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_show_all_chip.dart';

import 'helpers/harness.dart';

KitchenTimer running(
  String id,
  String name,
  Duration duration, {
  required DateTime now,
  Duration elapsed = Duration.zero,
}) => KitchenTimer.start(
  id: id,
  name: name,
  duration: duration,
  now: now.subtract(elapsed),
);

KitchenTimer paused(
  String id,
  String name,
  Duration duration,
  Duration remaining, {
  required DateTime createdAt,
}) => KitchenTimer.paused(
  id: id,
  name: name,
  duration: duration,
  pausedRemaining: remaining,
  createdAt: createdAt,
);

void main() {
  late Harness harness;

  setUp(() => LocaleSettings.setLocaleRaw('es'));
  tearDown(() => harness.dispose());

  /// Da tiempo a que lleguen los cambios del repositorio y se pinten.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  group('cocina vacía (05.1)', () {
    testWidgets(
      'enseña «Nada en el fuego» y empieza un tiempo guardado de un toque',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        harness = Harness();
        await harness.start();
        await harness.pump(tester, KitchenRoutes.base);

        expect(find.text('Cocina'), findsOneWidget);
        expect(find.text('Nada en el fuego'), findsOneWidget);
        expect(find.text('Pasta'), findsOneWidget);
        expect(find.text('Té'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Empezar Pasta, 10 min'));
        await settle(tester);

        expect(harness.repository.getTimers(), completion(hasLength(1)));
        expect(find.text('10:00'), findsOneWidget);
        expect(find.text('Quedan 10 min'), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets('«Otro tiempo» abre el nuevo temporizador', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);

      await tester.tap(find.text('Otro tiempo'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.create);
      expect(find.text('Nuevo temporizador'), findsOneWidget);
    });
  });

  group('todos los tiempos guardados', () {
    /// Dos más antiguos que los cuatro de serie: no caben en las dos filas.
    Future<void> addOlder() async {
      final DateTime old = DateTime.utc(2020);
      await harness.repository.saveSavedTime(
        SavedTime(
          id: 'lentejas',
          name: 'Lentejas',
          duration: const Duration(minutes: 35),
          lastUsedAt: old,
        ),
      );
      await harness.repository.saveSavedTime(
        SavedTime(
          id: 'pan',
          name: 'Pan',
          duration: const Duration(minutes: 25),
          lastUsedAt: old,
        ),
      );
    }

    testWidgets('si caben todos, no sale «Ver todos»', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.bySemanticsLabel(RegExp('Ver los')), findsNothing);
      semantics.dispose();
    });

    testWidgets(
      'desde la cocina vacía, «Ver todos» los enseña y tocar uno empieza',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        harness = Harness();
        await harness.start();
        await addOlder();
        final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
        await settle(tester);

        expect(find.bySemanticsLabel('Empezar Lentejas, 35 min'), findsNothing);
        await tester.tap(find.bySemanticsLabel('Ver los 6 tiempos guardados'));
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, KitchenRoutes.saved);
        expect(find.text('Tiempos guardados'), findsOneWidget);
        expect(find.byType(AppSavedChip), findsNWidgets(6));

        await tester.tap(find.bySemanticsLabel('Empezar Lentejas, 35 min'));
        await tester.pumpAndSettle();
        await settle(tester);

        expect(router.state.matchedLocation, KitchenRoutes.base);
        expect(find.text('35:00'), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets('desde el nuevo temporizador, tocar uno lo elige', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await addOlder();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.create));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(KitchenShowAllChip, 'Ver todos'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppSavedChip>(find.widgetWithText(AppSavedChip, 'Pasta'))
            .selected,
        isTrue,
      );

      await tester.tap(find.widgetWithText(AppSavedChip, 'Pan'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.create);
      expect(
        tester.widget<AppSettingsField>(find.byType(AppSettingsField)).value,
        'Pan',
      );
    });

    testWidgets('mantener pulsado uno abre «Editar tiempo»', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await addOlder();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.saved));
      await tester.pumpAndSettle();

      await tester.longPress(find.widgetWithText(AppSavedChip, 'Pan'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.editSavedOf('pan'));
      expect(find.text('Editar tiempo'), findsOneWidget);
    });

    testWidgets('cerrar vuelve sin empezar nada', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await addOlder();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.saved));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.base);
      expect(await harness.repository.getTimers(), isEmpty);
    });
  });

  group('un temporizador (05.2b)', () {
    testWidgets(
      'cuenta atrás en grande, pausa, sigue, +1 min y detener sin deshacer',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        final DateTime now = local(13, 32);
        harness = Harness(now: now);
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'pasta',
              'Pasta',
              const Duration(minutes: 10),
              now: now,
              elapsed: const Duration(minutes: 1, seconds: 36),
            ),
          ],
        );
        await harness.pump(tester, KitchenRoutes.base);

        expect(find.text('Pasta'), findsOneWidget);
        expect(find.text('08:24'), findsOneWidget);
        expect(find.text('Quedan 8 min'), findsOneWidget);
        expect(
          find.bySemanticsLabel('8 minutos y 24 segundos'),
          findsOneWidget,
        );

        harness.advance(const Duration(seconds: 4));
        await settle(tester);
        expect(find.text('08:20'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Pausar Pasta'));
        await settle(tester);
        expect(find.text('En pausa'), findsOneWidget);
        expect(find.bySemanticsLabel('Seguir con Pasta'), findsOneWidget);

        harness.advance(const Duration(minutes: 1));
        await settle(tester);
        expect(find.text('08:20'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Seguir con Pasta'));
        await settle(tester);
        expect(find.text('Quedan 8 min'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Añadir 1 minuto a Pasta'));
        await settle(tester);
        expect(find.text('09:20'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Detener Pasta'));
        await settle(tester);
        expect(find.text('Nada en el fuego'), findsOneWidget);
        expect(find.text('Deshacer'), findsNothing);
        expect(harness.scheduler.scheduled(), completion(isEmpty));
        semantics.dispose();
      },
    );

    testWidgets('«Nuevo» abre el nuevo temporizador', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(13, 32);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running('té', 'Té', const Duration(minutes: 4), now: now),
        ],
      );
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);

      await tester.tap(find.text('Nuevo'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.create);
    });
  });

  group('varios temporizadores (05.2)', () {
    testWidgets('tarjetas con el resumen y detener con deshacer durante 5 s', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final DateTime now = local(13, 32);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'a-pasta',
            'Pasta',
            const Duration(minutes: 10),
            now: now,
            elapsed: const Duration(minutes: 2),
          ),
          paused(
            'b-huevos',
            'Huevos',
            const Duration(minutes: 7),
            const Duration(minutes: 3),
            createdAt: now,
          ),
        ],
      );
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.text('Cocina'), findsOneWidget);
      expect(find.text('1 en marcha, 1 en pausa'), findsOneWidget);
      expect(find.text('Pasta'), findsOneWidget);
      expect(find.text('Huevos'), findsOneWidget);
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('03:00'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Añadir 1 minuto a Huevos'));
      await settle(tester);
      expect(find.text('04:00'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Seguir con Huevos'));
      await settle(tester);
      expect(find.text('2 en marcha'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Detener Pasta'));
      await settle(tester);
      expect(find.text('Detenida'), findsOneWidget);
      expect(find.text('Deshacer'), findsOneWidget);
      expect(find.text('5 s'), findsOneWidget);

      harness.advance(const Duration(seconds: 2));
      await settle(tester);
      expect(find.text('3 s'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await settle(tester);
      expect(find.text('Deshacer'), findsNothing);
      expect(find.text('2 en marcha'), findsOneWidget);
      expect(harness.repository.getTimer('a-pasta'), completion(isNotNull));

      await tester.tap(find.bySemanticsLabel('Detener Huevos'));
      await settle(tester);
      harness.advance(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Deshacer'), findsNothing);
      expect(find.text('Huevos'), findsNothing);
      expect(find.text('Quedan 8 min'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Añadir 1 minuto a Pasta'));
      await settle(tester);
      expect(find.text('Quedan 9 min'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('con más de tres, las tarjetas se deslizan', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(13, 32);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          for (int index = 0; index < 4; index++)
            running(
              't$index',
              'Temporizador $index',
              Duration(minutes: 5 + index),
              now: now,
            ),
        ],
      );
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.text('4 en marcha'), findsOneWidget);
      expect(find.byType(ListView), findsOneWidget);
      expect(find.text('Temporizador 0'), findsOneWidget);
    });
  });

  group('terminado (05.5)', () {
    testWidgets('a pantalla completa con «Añadir 1 min»', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'pasta',
            'Pasta',
            const Duration(minutes: 10),
            now: now,
            elapsed: const Duration(minutes: 9, seconds: 59),
          ),
        ],
      );
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.finished));
      await tester.pump();
      harness.advance(const Duration(seconds: 1));
      await settle(tester);

      expect(find.text('Pasta lista'), findsOneWidget);
      expect(
        find.text('Temporizador de 10 min · terminó a las 13:42'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Añadir 1 minuto a Pasta'));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.base);
      expect(find.text('01:00'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets(
      '«Detener» lo quita y vuelve al inicio si era la primera pantalla',
      (WidgetTester tester) async {
        final DateTime now = local(13, 42);
        harness = Harness(now: now);
        await harness.start(
          timers: <KitchenTimer>[
            running(
              'huevos',
              'Huevos',
              const Duration(minutes: 7),
              now: now,
              elapsed: const Duration(minutes: 8),
            ),
          ],
        );
        final GoRouter router = await harness.pump(
          tester,
          KitchenRoutes.finished,
        );

        expect(find.text('Huevos listos'), findsOneWidget);

        await tester.tap(find.text('Detener'));
        await settle(tester);
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, '/');
        expect(harness.repository.getTimers(), completion(isEmpty));
      },
    );

    testWidgets('en la cocina, los terminados sustituyen a las tarjetas', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'té',
            'Té',
            const Duration(minutes: 4),
            now: now,
            elapsed: const Duration(minutes: 5),
          ),
          running('pasta', 'Pasta', const Duration(minutes: 10), now: now),
        ],
      );
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.text('Té listo'), findsOneWidget);
      expect(find.text('Pasta'), findsNothing);
    });

    testWidgets('de noche, con la variante oscura del aviso', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(2, 10);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'té',
            'Té',
            const Duration(minutes: 4),
            now: now,
            elapsed: const Duration(minutes: 5),
          ),
        ],
      );
      await harness.pump(
        tester,
        KitchenRoutes.finished,
        theme: AppTheme.night,
        tone: AppTone.night,
      );

      final AppFullScreenAlert alert = tester.widget<AppFullScreenAlert>(
        find.byType(AppFullScreenAlert),
      );
      expect(alert.variant, AppFullScreenVariant.night);
    });

    testWidgets('no se cierra sola con otra pantalla encima', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'té',
            'Té',
            const Duration(minutes: 4),
            now: now,
            elapsed: const Duration(minutes: 5),
          ),
        ],
      );
      final GoRouter router = await harness.pump(
        tester,
        KitchenRoutes.finished,
      );
      unawaited(router.push(KitchenRoutes.create));
      await tester.pumpAndSettle();

      await harness.dependencies.removeFinished();
      await settle(tester);
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.create);
      expect(find.text('Nuevo temporizador'), findsOneWidget);
    });
  });

  group('varios terminados (05.6)', () {
    testWidgets('dos: ✓ en cada uno y «Parar los dos»', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'a',
            'Pasta',
            const Duration(minutes: 10),
            now: now,
            elapsed: const Duration(minutes: 11),
          ),
          running(
            'b',
            'Huevos',
            const Duration(minutes: 7),
            now: now,
            elapsed: const Duration(minutes: 8),
          ),
          running('c', 'Arroz', const Duration(minutes: 18), now: now),
        ],
      );
      final GoRouter router = await harness.pump(
        tester,
        KitchenRoutes.finished,
      );

      expect(find.text('Dos listos'), findsOneWidget);
      expect(
        find.text('Para cada uno con ✓ o los dos a la vez'),
        findsOneWidget,
      );
      expect(find.text('Lista'), findsOneWidget);
      expect(find.text('Listos'), findsOneWidget);
      expect(find.text('Arroz'), findsNothing);

      await tester.tap(find.text('Parar los dos'));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, '/');
      expect(harness.repository.getTimers(), completion(hasLength(1)));
      semantics.dispose();
    });

    testWidgets('el ✓ de una tarjeta deja el otro a pantalla completa', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          running(
            'a',
            'Pasta',
            const Duration(minutes: 10),
            now: now,
            elapsed: const Duration(minutes: 11),
          ),
          running(
            'b',
            'Huevos',
            const Duration(minutes: 7),
            now: now,
            elapsed: const Duration(minutes: 8),
          ),
        ],
      );
      await harness.pump(tester, KitchenRoutes.finished);

      await tester.tap(find.bySemanticsLabel('Listo, Pasta'));
      await settle(tester);

      expect(find.text('Huevos listos'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('tres o más: «Parar todos» en la cabecera', (
      WidgetTester tester,
    ) async {
      final DateTime now = local(13, 42);
      harness = Harness(now: now);
      await harness.start(
        timers: <KitchenTimer>[
          for (int index = 0; index < 3; index++)
            running(
              't$index',
              'Té $index',
              const Duration(minutes: 4),
              now: now,
              elapsed: const Duration(minutes: 5),
            ),
        ],
      );
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.text('3 listos'), findsOneWidget);
      expect(find.text('Para cada uno con ✓ o todos a la vez'), findsOneWidget);

      await tester.tap(find.text('Parar todos'));
      await settle(tester);

      expect(find.text('Nada en el fuego'), findsOneWidget);
    });
  });

  group('nuevo temporizador (05.3) y nombre (05.4)', () {
    testWidgets('preselecciona el guardado más reciente y empieza', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.create));
      await tester.pumpAndSettle();

      final AppSettingsField field = tester.widget<AppSettingsField>(
        find.byType(AppSettingsField),
      );
      expect(field.value, 'Pasta');
      final AppSavedChip chip = tester.widget<AppSavedChip>(
        find.widgetWithText(AppSavedChip, 'Pasta'),
      );
      expect(chip.selected, isTrue);

      await tester.tap(find.widgetWithText(AppSavedChip, 'Té'));
      await tester.pump();
      expect(
        tester.widget<AppSettingsField>(find.byType(AppSettingsField)).value,
        'Té',
      );

      await tester.tap(find.text('Empezar'));
      await settle(tester);
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.base);
      expect(find.text('04:00'), findsOneWidget);
    });

    testWidgets(
      'las ruedas cambian minutos y segundos; con 0:00 no se puede empezar',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        harness = Harness();
        await harness.start();
        await harness.pump(tester, KitchenRoutes.create);

        final List<AppWheelPicker> wheels = tester
            .widgetList<AppWheelPicker>(find.byType(AppWheelPicker))
            .toList();
        expect(wheels.first.selectedIndex, 10);
        wheels.first.onChanged(0);
        wheels.last.onChanged(0);
        await tester.pumpAndSettle();

        final AppButton start = tester.widget<AppButton>(
          find.widgetWithText(AppButton, 'Empezar'),
        );
        expect(start.onPressed, isNull);

        tester
            .widgetList<AppWheelPicker>(find.byType(AppWheelPicker))
            .last
            .onChanged(45);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AppButton>(find.widgetWithText(AppButton, 'Empezar'))
              .onPressed,
          isNotNull,
        );
        semantics.dispose();
      },
    );

    testWidgets('el nombre se escribe en 05.4 y vuelve a 05.3', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
      unawaited(router.push(KitchenRoutes.create));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AppSettingsField));
      await tester.pumpAndSettle();
      expect(router.state.matchedLocation, KitchenRoutes.name);
      expect(find.text('Pasta'), findsWidgets);

      await tester.enterText(find.byType(TextField), '  Lentejas ');
      await tester.tap(find.text('Listo'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.create);
      expect(
        tester.widget<AppSettingsField>(find.byType(AppSettingsField)).value,
        'Lentejas',
      );

      await tester.tap(find.text('Empezar'));
      await settle(tester);
      await tester.pumpAndSettle();

      final List<SavedTime> saved = await harness.repository.getSavedTimes();
      expect(saved.first.name, 'Lentejas');
      expect(find.text('Lentejas'), findsOneWidget);
    });

    testWidgets(
      'las sugerencias rellenan el campo y cerrar no cambia el nombre',
      (WidgetTester tester) async {
        harness = Harness();
        await harness.start();
        final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
        unawaited(router.push(KitchenRoutes.create));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppSettingsField));
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(AppSavedChip, 'Horno'));
        await tester.pump();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Horno',
        );

        await tester.tap(find.bySemanticsLabel('Cerrar sin cambiar el nombre'));
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, KitchenRoutes.create);
        expect(
          tester.widget<AppSettingsField>(find.byType(AppSettingsField)).value,
          'Pasta',
        );
      },
    );

    testWidgets(
      'sin nombre enseña «Sin nombre»; enviar con el teclado también vale',
      (WidgetTester tester) async {
        harness = Harness();
        await harness.start();
        final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
        unawaited(router.push(KitchenRoutes.create));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppSettingsField));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), '');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, KitchenRoutes.create);
        expect(find.text('Sin nombre'), findsOneWidget);
      },
    );

    testWidgets(
      'cerrar sin empezar vuelve al inicio si era la primera pantalla',
      (WidgetTester tester) async {
        harness = Harness();
        await harness.start();
        final GoRouter router = await harness.pump(
          tester,
          KitchenRoutes.create,
        );

        await tester.tap(find.bySemanticsLabel('Cerrar sin empezar'));
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, '/');
        expect(harness.repository.getTimers(), completion(isEmpty));
      },
    );

    testWidgets('la ruta del nombre sin texto empieza vacía', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, KitchenRoutes.name);

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });
  });

  group('editar tiempos guardados', () {
    testWidgets(
      'mantener pulsada una ficha de 05.3 abre «Editar tiempo» y guarda',
      (WidgetTester tester) async {
        harness = Harness();
        await harness.start();
        final GoRouter router = await harness.pump(tester, KitchenRoutes.base);
        unawaited(router.push(KitchenRoutes.create));
        await tester.pumpAndSettle();

        await tester.longPress(find.widgetWithText(AppSavedChip, 'Arroz'));
        await tester.pumpAndSettle();
        expect(find.text('Editar tiempo'), findsOneWidget);
        expect(
          tester.widget<AppSettingsField>(find.byType(AppSettingsField)).value,
          'Arroz',
        );

        await tester.tap(find.byType(AppSettingsField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Arroz integral');
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        expect(router.state.matchedLocation, KitchenRoutes.create);
        expect(
          find.widgetWithText(AppSavedChip, 'Arroz integral'),
          findsOneWidget,
        );
        expect(
          (await harness.repository.getSavedTimes())[2].duration,
          const Duration(minutes: 18),
        );
      },
    );

    testWidgets('«Borrar» quita la ficha; también desde la cocina vacía', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(tester, KitchenRoutes.base);

      await tester.longPress(find.widgetWithText(AppSavedChip, 'Té'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borrar'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, KitchenRoutes.base);
      expect(find.widgetWithText(AppSavedChip, 'Té'), findsNothing);
      expect(await harness.repository.getSavedTimes(), hasLength(3));
    });

    testWidgets('un tiempo que ya no existe no se puede guardar ni borrar', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, KitchenRoutes.editSavedOf('desconocido'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Guardar'))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Borrar'))
            .onPressed,
        isNull,
      );
    });
  });

  group('sin alarmas exactas', () {
    testWidgets('la cocina sigue funcionando', (WidgetTester tester) async {
      harness = Harness(
        permissions: const AlarmPermissions(
          exactAlarms: false,
          notifications: true,
          fullScreen: true,
        ),
      );
      await harness.start();
      await harness.pump(tester, KitchenRoutes.base);

      expect(find.text('Nada en el fuego'), findsOneWidget);
    });
  });
}
