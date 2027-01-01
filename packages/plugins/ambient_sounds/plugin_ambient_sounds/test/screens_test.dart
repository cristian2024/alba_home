import 'dart:async';

import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_ambient_sounds/plugin_ambient_sounds.dart';

import 'helpers/harness.dart';

AppSoundTile tileOf(WidgetTester tester, String name) =>
    tester.widget<AppSoundTile>(find.widgetWithText(AppSoundTile, name));

AppStepper stepperOf(WidgetTester tester) =>
    tester.widget<AppStepper>(find.byType(AppStepper));

void main() {
  late Harness harness;

  tearDown(() => harness.dispose());

  group('selector (04.1)', () {
    testWidgets('título, pista y los ocho sonidos', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      expect(find.text('Sonidos'), findsOneWidget);
      expect(find.text('Toca uno para dormir con él'), findsOneWidget);
      expect(find.byType(AppSoundTile), findsNWidgets(8));
      expect(find.text('Suave y constante'), findsOneWidget);
      expect(find.text('Noche de verano'), findsOneWidget);
      expect(tileOf(tester, 'Lluvia').selected, isFalse);
      expect(tileOf(tester, 'Lluvia').tone, AppTone.surface);
    });

    testWidgets('cuatro por fila, como en Penpot', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      expect(
        tester.getCenter(find.text('Sonidos')).dy,
        AppSizes.controlLarge / 2,
      );
      expect(tester.getTopLeft(find.text('Sonidos')).dx, 32);
      expect(
        tester.getTopLeft(find.widgetWithText(AppSoundTile, 'Lluvia')),
        const Offset(29.5, 88),
      );
      expect(
        tester.getTopLeft(find.widgetWithText(AppSoundTile, 'Ruido marrón')),
        const Offset(665.5, 88),
      );
      expect(
        tester.getTopLeft(find.widgetWithText(AppSoundTile, 'Viento')),
        const Offset(29.5, 252),
      );
    });
  });

  group('reproduciendo (04.2)', () {
    testWidgets('tocar un sonido lo pone: cabecera, volumen, apagado y pausa', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(find.text('sonando'), findsOneWidget);
      expect(find.text('Volumen 40 %'), findsOneWidget);
      expect(find.text('Apagar a las 23:45'), findsOneWidget);
      expect(find.text('Reproduciendo'), findsOneWidget);
      expect(tileOf(tester, 'Lluvia').selected, isTrue);
      expect(find.bySemanticsLabel('Pausar Lluvia'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Apagado automático: a las 23:45. Cambiar'),
        findsOneWidget,
      );
      expect(stepperOf(tester).semanticValue, 'Volumen al 40 %');
      expect(harness.playback.state.isPlaying, isTrue);
      semantics.dispose();
    });

    testWidgets('tocar el que suena lo pausa y lo sigue', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);
      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.byType(AppSoundTile).first);
      await tester.pump();
      await tester.pump();
      expect(find.text('en pausa'), findsOneWidget);
      expect(find.text('En pausa'), findsOneWidget);
      expect(find.bySemanticsLabel('Seguir con Lluvia'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Seguir con Lluvia'));
      await tester.pump();
      await tester.pump();
      expect(find.text('sonando'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('otro sonido sustituye al que suena', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);
      await tester.tap(find.text('Lluvia'));
      await tester.pump();

      await tester.tap(find.text('Olas'));
      await tester.pump();
      await tester.pump();

      expect(tileOf(tester, 'Olas').selected, isTrue);
      expect(harness.playback.state.track?.id, AmbientSoundCatalog.waves);
    });

    testWidgets(
      'el volumen sube y baja; en el límite el botón queda desactivado',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        harness = Harness(
          preferences: SoundPreferences(volume: SoundVolume(90)),
        );
        await harness.start();
        await harness.pump(tester, AmbientSoundsRoutes.base);
        await tester.tap(find.text('Lluvia'));
        await tester.pump();

        await tester.tap(find.bySemanticsLabel('Subir el volumen'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Volumen 100 %'), findsOneWidget);
        expect(stepperOf(tester).onIncrement, isNull);

        await tester.tap(find.bySemanticsLabel('Bajar el volumen'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Volumen 90 %'), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets('los nombres largos caben enteros en la cabecera', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      await tester.tap(find.text('Ruido marrón'));
      await tester.pump();
      await tester.pump();

      // El primero es el de la cabecera; el otro, el de su tarjeta.
      final Finder header = find.text('Ruido marrón').first;
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
        header,
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        tester.getTopLeft(find.text('sonando')).dy,
        greaterThan(tester.getBottomLeft(header).dy - 1),
      );
    });

    testWidgets('sin apagado, «No se apaga»', (WidgetTester tester) async {
      harness = Harness(
        preferences: SoundPreferences(timer: SleepTimerOption.never),
      );
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(find.text('No se apaga'), findsOneWidget);
    });
  });

  group('no se pudo reproducir (04.5)', () {
    testWidgets('el aviso con «Reintentar» y los sonidos debajo', (
      WidgetTester tester,
    ) async {
      harness = Harness(unplayable: <String>{AmbientSoundCatalog.rain});
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);

      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(find.text('No se pudo reproducir Lluvia'), findsOneWidget);
      expect(
        find.text('Falta el archivo o está dañado. Prueba otro sonido.'),
        findsOneWidget,
      );
      expect(find.text('Sonidos'), findsOneWidget);
      expect(find.text('Toca uno para dormir con él'), findsNothing);
      expect(
        tester.getTopLeft(find.byType(AppAlertBanner)),
        const Offset(32, 80),
      );
      expect(
        tester.getTopLeft(find.widgetWithText(AppSoundTile, 'Lluvia')).dy,
        192,
      );

      final int saves = harness.repository.saves;
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      await tester.pump();
      expect(harness.repository.saves, saves + 1);

      await tester.tap(find.text('Olas'));
      await tester.pump();
      await tester.pump();
      expect(find.text('No se pudo reproducir Lluvia'), findsNothing);
    });

    testWidgets('de noche, el aviso es de noche', (WidgetTester tester) async {
      harness = Harness(unplayable: <String>{AmbientSoundCatalog.rain});
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base, night: true);

      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(
        tester.widget<AppAlertBanner>(find.byType(AppAlertBanner)).variant,
        AppBannerVariant.night,
      );
    });
  });

  group('de noche (04.2n)', () {
    testWidgets('parado, la cuadrícula en negro y ámbar', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base, night: true);

      expect(tileOf(tester, 'Lluvia').tone, AppTone.night);
    });

    testWidgets('sonando, el sonido y tres botones grandes', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base, night: true);

      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(AppSoundTile), findsNothing);
      expect(find.text('Lluvia'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Lluvia')).dx,
        AppLayout.screenWidth / 2,
      );
      expect(tester.getTopLeft(find.byType(AppIcon).first).dy, 72);
      expect(find.text('Pausa'), findsOneWidget);
      expect(find.text('Apagar a las 23:45'), findsOneWidget);
      expect(find.text('Cambiar sonido'), findsOneWidget);
      for (final AppButton button in tester.widgetList<AppButton>(
        find.byType(AppButton),
      )) {
        expect(button.variant, AppButtonVariant.night);
        expect(button.size, AppButtonSize.large);
      }
    });

    testWidgets('«Pausa» pausa y «Seguir» sigue', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base, night: true);
      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Pausa'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Seguir'), findsOneWidget);

      await tester.tap(find.text('Seguir'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Pausa'), findsOneWidget);
    });

    testWidgets('«Cambiar sonido» muestra la cuadrícula y al elegir vuelve', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base, night: true);
      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Cambiar sonido'));
      await tester.pump();
      expect(find.byType(AppSoundTile), findsNWidgets(8));

      await tester.tap(find.text('Olas'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppSoundTile), findsNothing);
      expect(find.text('Olas'), findsOneWidget);
    });
  });

  group('apagar el sonido (04.3)', () {
    testWidgets('el botón del apagado abre las opciones con la elegida marcada', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.base);
      await tester.tap(find.text('Lluvia'));
      await tester.pump();

      await tester.tap(find.text('Apagar a las 23:45'));
      await tester.pumpAndSettle();

      expect(find.text('Apagar el sonido'), findsOneWidget);
      expect(find.text('Lluvia'), findsOneWidget);
      expect(find.byType(AppSavedChip), findsNWidgets(6));
      expect(
        tester
            .widget<AppSavedChip>(find.widgetWithText(AppSavedChip, '30 min'))
            .selected,
        isTrue,
      );
      expect(
        find.text(
          'Se apagará a las 23:45.\nEl último minuto baja poco a poco para no despertarte.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tres columnas centradas, como en Penpot', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.timer);

      expect(
        tester.getCenter(find.widgetWithText(AppSavedChip, '15 min')).dx,
        279.5,
      );
      expect(
        tester.getCenter(find.widgetWithText(AppSavedChip, '30 min')).dx,
        445.5,
      );
      expect(
        tester.getCenter(find.widgetWithText(AppSavedChip, 'No apagar')).dx,
        611.5,
      );
      expect(
        tester.getTopLeft(find.widgetWithText(AppSavedChip, '15 min')).dy,
        104,
      );
      expect(
        tester.getTopLeft(find.widgetWithText(AppSavedChip, '1 hora')).dy,
        192,
      );
      expect(tester.getTopLeft(find.textContaining('Se apagará')).dy, 300);
    });

    testWidgets('elegir una opción la guarda y cambia la hora', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.timer);

      await tester.tap(find.text('1 hora'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text(
          'Se apagará a las 0:15.\nEl último minuto baja poco a poco para no despertarte.',
        ),
        findsOneWidget,
      );
      expect((await harness.repository.get()).timer, SleepTimerOption.hour1);

      await tester.tap(find.text('No apagar'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Sonará hasta que lo pares.'), findsOneWidget);
    });

    testWidgets('sin sonido, sin nombre en la cabecera', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, AmbientSoundsRoutes.timer);

      expect(find.text('Lluvia'), findsNothing);
    });

    testWidgets('«Volver» vuelve a los sonidos', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(
        tester,
        AmbientSoundsRoutes.base,
      );
      unawaited(router.push(AmbientSoundsRoutes.timer));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AmbientSoundsRoutes.base);
      expect(find.text('Toca uno para dormir con él'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('abierta directamente, «Volver» lleva a los sonidos', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      harness = Harness();
      await harness.start();
      final GoRouter router = await harness.pump(
        tester,
        AmbientSoundsRoutes.timer,
      );

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AmbientSoundsRoutes.base);
      semantics.dispose();
    });
  });

  group('en el teléfono (891 × 377 tras AppViewport)', () {
    testWidgets('la cuadrícula cabe con desplazamiento', (
      WidgetTester tester,
    ) async {
      harness = Harness();
      await harness.start();
      await harness.pump(
        tester,
        AmbientSoundsRoutes.base,
        size: const Size(891, 377),
      );
      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Grillos'), 50);
      expect(find.text('Grillos').hitTestable(), findsOneWidget);
    });

    testWidgets('de noche, los botones se ven', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(
        tester,
        AmbientSoundsRoutes.base,
        night: true,
        size: const Size(891, 377),
      );
      await tester.tap(find.text('Lluvia'));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Cambiar sonido').hitTestable(), findsOneWidget);
    });
  });
}
