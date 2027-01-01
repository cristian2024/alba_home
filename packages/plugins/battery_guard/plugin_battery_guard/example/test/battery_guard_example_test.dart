import 'package:battery_guard_example/main.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cada situación dibuja su banner y «Entendido» lo quita', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // De madrugada: el resultado no depende de la hora a la que se abre.
    final ExampleWorld world = ExampleWorld(
      refreshEvery: null,
      now: DateTime(2026, 12, 8, 0, 10),
    );
    await world.start();

    await tester.pumpWidget(BatteryGuardExampleApp(world: world));
    await tester.pumpAndSettle();
    expect(find.byType(AppAlertBanner), findsNothing);

    await tester.tap(find.text('07.5 · 22 %'));
    await tester.pumpAndSettle();
    expect(find.text('Con 22 % no llega a las 6:30'), findsOneWidget);
    expect(find.text('En riesgo'), findsOneWidget);

    await tester.ensureVisible(find.text('Entendido'));
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.byType(AppAlertBanner), findsNothing);
    expect(find.text('22 %'), findsOneWidget);

    await tester.tap(find.text('Avisos de batería'));
    await tester.pumpAndSettle();
    expect(find.text('20 %'), findsOneWidget);
    await world.plugin.dispose();
  });
}
