import 'package:appliance_mode_example/main.dart';
import 'package:core_display/testing.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('enchufar y desenchufar cambia si la pantalla se apaga sola', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ExampleWorld world = ExampleWorld(display: InMemoryDisplayControl());
    await world.start();

    await tester.pumpWidget(ApplianceModeExampleApp(world: world));
    await tester.pumpAndSettle();
    expect(find.text('La pantalla no se apaga'), findsOneWidget);
    expect(find.text('Sin barras del sistema'), findsOneWidget);

    await tester.tap(find.text('Desenchufar'));
    await tester.pumpAndSettle();
    expect(find.text('La pantalla se apaga sola'), findsOneWidget);

    await tester.tap(find.text('Enchufar'));
    await tester.pumpAndSettle();
    expect(find.text('La pantalla no se apaga'), findsOneWidget);
    await world.plugin.dispose();
  });
}
