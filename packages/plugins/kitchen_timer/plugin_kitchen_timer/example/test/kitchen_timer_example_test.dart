import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitchen_timer_example/main.dart';

void main() {
  testWidgets(
    'cada situación dibuja sus bloques y la cocina; los terminados, su aviso',
    (WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(
          AppLayout.screenWidth,
          AppLayout.screenHeight,
        )
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final FixedClock clock = FixedClock(DateTime.utc(2026, 11, 18, 18, 32));
      final ExampleWorld world = ExampleWorld(clock: clock);
      await world.start();

      await tester.pumpWidget(KitchenTimerExampleApp(world: world));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusBlock), findsNothing);

      await tester.tap(find.text('05.2 · tres'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusBlock), findsNWidgets(2));
      expect(find.text('8:24'), findsOneWidget);

      await tester.tap(find.text('Cocina'));
      await tester.pumpAndSettle();
      expect(find.text('2 en marcha, 1 en pausa'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('05.5 · en 5 s'));
      await tester.pumpAndSettle();
      expect(find.text('Ver el aviso'), findsNothing);
      clock.advance(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ver el aviso'));
      await tester.pumpAndSettle();
      expect(find.text('Pasta lista'), findsOneWidget);
      await tester.tap(find.text('Detener'));
      await tester.pumpAndSettle();
      expect(find.text('Ver el aviso'), findsNothing);

      await tester.tap(find.text('05.1 · vacía'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusBlock), findsNothing);

      await world.dispose();
    },
  );
}
