import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:plugin_kitchen_timer/plugin_kitchen_timer.dart';
import 'package:plugin_kitchen_timer/src/i18n/strings.g.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_layout.dart';
import 'package:plugin_kitchen_timer/src/presentation/common/kitchen_show_all_chip.dart';

import 'helpers/harness.dart';

/// Lo que de verdad queda en el Mate 20 Lite: con su densidad de fábrica y el
/// factor mínimo de `AppViewport`, 857 de ancho, y la barra de estado se
/// come 34 de los 411 de alto.
abstract final class PhoneFit {
  static const Size size = Size(857, 411);
  static const double statusBar = 34;

  /// SwiftKey en horizontal, con su barra de herramientas y las sugerencias.
  static const double keyboard = 290;
}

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

void main() {
  late Harness harness;

  setUp(() => LocaleSettings.setLocaleRaw('es'));
  tearDown(() => harness.dispose());

  /// Todo texto que se ve cae dentro de la zona útil; en las pantallas del
  /// modo, además, por encima de los puntos del selector de modos.
  void expectInside(WidgetTester tester, {required bool mode}) {
    final double bottom =
        PhoneFit.size.height - (mode ? KitchenLayout.modeDotsClearance : 0);
    final Rect usable = Rect.fromLTRB(
      0,
      PhoneFit.statusBar,
      PhoneFit.size.width,
      bottom,
    );
    for (final Element text in find.byType(Text).hitTestable().evaluate()) {
      final Rect rect = tester.getRect(
        find.byElementPredicate((Element element) => element == text),
      );
      final String label = (text.widget as Text).data ?? '';
      expect(
        usable.contains(rect.topLeft) &&
            usable.contains(rect.bottomRight - const Offset(0.01, 0.01)),
        isTrue,
        reason: '«$label» en $rect se sale de $usable',
      );
    }
  }

  Future<GoRouter> pumpPhone(WidgetTester tester, String location) async {
    final GoRouter router = await harness.pump(
      tester,
      location,
      size: PhoneFit.size,
      topInset: PhoneFit.statusBar,
    );
    await tester.pump();
    return router;
  }

  testWidgets('05.1 cabe con sus dos filas de fichas', (
    WidgetTester tester,
  ) async {
    harness = Harness();
    await harness.start();
    await pumpPhone(tester, KitchenRoutes.base);
    expect(find.text('Té'), findsOneWidget);
    expectInside(tester, mode: true);
  });

  testWidgets('05.2b cabe', (WidgetTester tester) async {
    final DateTime now = local(13, 32);
    harness = Harness(now: now);
    await harness.start(
      timers: <KitchenTimer>[
        running('pasta', 'Pasta', const Duration(minutes: 10), now: now),
      ],
    );
    await pumpPhone(tester, KitchenRoutes.base);
    expect(find.text('10:00'), findsOneWidget);
    expectInside(tester, mode: true);
  });

  testWidgets('05.2 cabe con tres tarjetas', (WidgetTester tester) async {
    final DateTime now = local(13, 32);
    harness = Harness(now: now);
    await harness.start(
      timers: <KitchenTimer>[
        running('a', 'Pasta', const Duration(minutes: 10), now: now),
        running('b', 'Huevos', const Duration(minutes: 7), now: now),
        running('c', 'Arroz', const Duration(minutes: 18), now: now),
      ],
    );
    await pumpPhone(tester, KitchenRoutes.base);
    expect(find.text('Arroz'), findsOneWidget);
    expectInside(tester, mode: true);
  });

  testWidgets('05.3 cabe con las cuatro fichas', (WidgetTester tester) async {
    harness = Harness();
    await harness.start();
    await pumpPhone(tester, KitchenRoutes.create);
    await tester.pumpAndSettle();
    expect(find.text('Nuevo temporizador'), findsOneWidget);
    expect(find.byType(AppSavedChip).hitTestable(), findsNWidgets(4));
    expectInside(tester, mode: false);
  });

  testWidgets(
    '05.3 con más tiempos de los que caben enseña tres y «Ver todos»',
    (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.repository.saveSavedTime(
        SavedTime(
          id: 'pan',
          name: 'Pan',
          duration: const Duration(minutes: 25),
          lastUsedAt: DateTime.utc(2020),
        ),
      );
      await pumpPhone(tester, KitchenRoutes.create);
      await tester.pumpAndSettle();
      expect(find.byType(AppSavedChip).hitTestable(), findsNWidgets(3));
      expect(find.byType(KitchenShowAllChip).hitTestable(), findsOneWidget);
      expectInside(tester, mode: false);
    },
  );

  testWidgets('05.4 cabe', (WidgetTester tester) async {
    harness = Harness();
    await harness.start();
    final GoRouter router = await pumpPhone(tester, KitchenRoutes.create);
    unawaited(router.push(KitchenRoutes.name));
    await tester.pumpAndSettle();
    expectInside(tester, mode: false);
  });

  testWidgets(
    '05.4 con el teclado abierto deja el campo a la vista, en la cabecera',
    (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      final GoRouter router = await pumpPhone(tester, KitchenRoutes.create);
      unawaited(router.push(KitchenRoutes.name));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: PhoneFit.keyboard);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final Rect field = tester.getRect(find.byType(TextField));
      expect(field.top, greaterThanOrEqualTo(PhoneFit.statusBar));
      expect(
        field.bottom,
        lessThanOrEqualTo(PhoneFit.size.height - PhoneFit.keyboard),
      );
      expect(find.text('Nombre'), findsNothing);
      expect(find.text('Horno'), findsNothing);
      expect(tester.testTextInput.hasAnyClients, isTrue);
    },
  );

  testWidgets('«Editar tiempo» cabe', (WidgetTester tester) async {
    harness = Harness();
    await harness.start();
    final String id = (await harness.repository.getSavedTimes()).first.id;
    await pumpPhone(tester, KitchenRoutes.editSavedOf(id));
    await tester.pumpAndSettle();
    expect(find.text('Borrar'), findsOneWidget);
    expectInside(tester, mode: false);
  });

  testWidgets('05.5 cabe', (WidgetTester tester) async {
    final DateTime now = local(13, 32);
    harness = Harness(now: now);
    await harness.start(
      timers: <KitchenTimer>[
        running(
          'pasta',
          'Pasta',
          const Duration(minutes: 10),
          now: now,
          elapsed: const Duration(minutes: 11),
        ),
      ],
    );
    await pumpPhone(tester, KitchenRoutes.finished);
    expect(find.text('Pasta lista'), findsOneWidget);
    expectInside(tester, mode: false);
  });

  testWidgets('05.6 cabe', (WidgetTester tester) async {
    final DateTime now = local(13, 32);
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
    await pumpPhone(tester, KitchenRoutes.finished);
    expectInside(tester, mode: false);
  });
}
