import 'package:agenda_example/main.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_clock/wall_clock.dart';

void main() {
  testWidgets(
    'cada situación dibuja sus bloques y la agenda; lo que toca ahora, su aviso',
    (WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(
          AppLayout.screenWidth,
          AppLayout.screenHeight,
        )
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final FixedClock clock = FixedClock(DateTime.utc(2026, 11, 18, 18, 32));
      final ExampleWorld world = ExampleWorld(
        clock: clock,
        wallClock: const FixedOffsetWallClock(Duration(hours: -5)),
      );
      await world.start();

      await tester.pumpWidget(AgendaExampleApp(world: world));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusBlock), findsNothing);

      await tester.tap(find.text('10.1 · con cosas'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusBlock), findsNWidgets(2));
      await tester.tap(find.text('Agenda'));
      await tester.pumpAndSettle();
      expect(find.text('1 pendiente'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('10.10 · en un minuto'));
      await tester.pumpAndSettle();
      expect(find.text('Ver el aviso'), findsNothing);
      clock.advance(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver el aviso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hecho'));
      await tester.pumpAndSettle();
      expect(find.text('Ver el aviso'), findsNothing);

      await world.dispose();
    },
  );
}
