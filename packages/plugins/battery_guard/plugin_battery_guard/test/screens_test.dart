import 'dart:async';

import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_battery_guard/plugin_battery_guard.dart';

import 'helpers/harness.dart';

AppFullScreenAlert alertOf(WidgetTester tester) =>
    tester.widget<AppFullScreenAlert>(find.byType(AppFullScreenAlert));

AppStepper stepperOf(WidgetTester tester, int index) =>
    tester.widget<AppStepper>(find.byType(AppStepper).at(index));

void main() {
  late Harness harness;

  tearDown(() => harness.dispose());

  group('batería crítica (07.3)', () {
    testWidgets('título, texto y botones, con la alarma de las 6:30', (
      WidgetTester tester,
    ) async {
      harness = Harness(status: unplugged(5), next: alarmAt630());
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);

      expect(find.text('Batería crítica · 5 %'), findsOneWidget);
      expect(
        find.text(
          'Conecta el cargador: sin él, la alarma de las 6:30 no sonará. Te lo recuerdo al 3 %.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ver ajustes'), findsOneWidget);
      expect(find.text('Entendido'), findsOneWidget);
      expect(alertOf(tester).variant, AppFullScreenVariant.danger);
      expect(alertOf(tester).icon, AppIcons.batteryAlert);
    });

    testWidgets('al 3 % y sin alarma, sin recordatorio', (
      WidgetTester tester,
    ) async {
      harness = Harness(status: unplugged(3));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);

      expect(
        find.text(
          'Conecta el cargador: sin él, el teléfono se apagará pronto.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('de noche, en negro y ámbar (07.3n)', (
      WidgetTester tester,
    ) async {
      harness = Harness(
        now: local(0, 12),
        status: unplugged(5),
        next: alarmAt630(),
      );
      await harness.start();
      await harness.pump(
        tester,
        BatteryGuardRoutes.critical,
        theme: AppTheme.night,
        tone: AppTone.night,
      );

      expect(alertOf(tester).variant, AppFullScreenVariant.night);
    });

    testWidgets('«Entendido» la acepta y vuelve', (WidgetTester tester) async {
      harness = Harness(status: unplugged(5));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('al enchufar se cierra sola', (WidgetTester tester) async {
      harness = Harness(status: unplugged(5));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);

      harness.reader.set(charging(5));
      await tester.pumpAndSettle();

      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('«Ver ajustes» abre los avisos de batería', (
      WidgetTester tester,
    ) async {
      harness = Harness(status: unplugged(5));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);

      await tester.tap(find.text('Ver ajustes'));
      await tester.pumpAndSettle();

      expect(find.text('Avisos de batería'), findsOneWidget);
    });

    testWidgets('sin crítica pendiente se cierra', (WidgetTester tester) async {
      harness = Harness(status: unplugged(64));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.critical);
      await tester.pumpAndSettle();

      expect(find.byType(AppFullScreenAlert), findsNothing);
      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets(
      'al enchufar con los avisos encima, los deja y se cierra al volver',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        harness = Harness(status: unplugged(5));
        await harness.start();
        final GoRouter router = await harness.pump(tester, '/');
        unawaited(router.push(BatteryGuardRoutes.critical));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ver ajustes'));
        await tester.pumpAndSettle();

        harness.reader.set(charging(5));
        await tester.pumpAndSettle();

        expect(find.text('Avisos de batería'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Volver'));
        await tester.pumpAndSettle();

        expect(find.text('inicio'), findsOneWidget);
        expect(router.state.matchedLocation, '/');
        semantics.dispose();
      },
    );
  });

  group('avisos de batería (08.3)', () {
    testWidgets('los tres umbrales con sus valores', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.settings);

      expect(find.text('Avisos de batería'), findsOneWidget);
      expect(find.text('Batería baja'), findsOneWidget);
      expect(find.text('Aviso para enchufar el cargador'), findsOneWidget);
      expect(find.text('Carga alta'), findsOneWidget);
      expect(
        find.text('Aviso para desenchufar y cuidar la batería'),
        findsOneWidget,
      );
      expect(find.text('Temperatura'), findsOneWidget);
      expect(find.text('Aviso si el teléfono se calienta'), findsOneWidget);
      expect(find.text('20 %'), findsOneWidget);
      expect(find.text('80 %'), findsOneWidget);
      expect(find.text('42 °C'), findsOneWidget);
      expect(
        stepperOf(tester, 0).decrementLabel,
        'Bajar el aviso de batería baja',
      );
      expect(
        stepperOf(tester, 2).incrementLabel,
        'Subir el aviso de temperatura',
      );
    });

    testWidgets('cada paso se guarda al momento', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.settings);

      await tester.tap(find.bySemanticsLabel('Subir el aviso de batería baja'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Bajar el aviso de temperatura'));
      await tester.pump();
      await tester.pump();

      expect(find.text('25 %'), findsOneWidget);
      expect(find.text('41 °C'), findsOneWidget);
      expect(
        await harness.repository.get(),
        BatteryThresholds(low: 25, temperature: 41),
      );
      semantics.dispose();
    });

    testWidgets('en el límite, el botón queda desactivado', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.repository.save(BatteryThresholds(low: 40, high: 60));
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.settings);

      expect(stepperOf(tester, 0).onIncrement, isNull);
      expect(stepperOf(tester, 0).onDecrement, isNotNull);
      expect(stepperOf(tester, 1).onDecrement, isNull);
    });

    testWidgets('«Volver» sale de la pantalla', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(
        tester,
        BatteryGuardRoutes.settings,
      );

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, '/');
      semantics.dispose();
    });

    testWidgets('cabe en el teléfono con la barra de estado (780 × 330)', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, BatteryGuardRoutes.settings);
      tester.view.physicalSize = const Size(780, 330);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Temperatura'), 50);
      expect(find.text('Temperatura').hitTestable(), findsOneWidget);
    });
  });
}
