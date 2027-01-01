import 'package:ambient_sounds_example/main.dart';
import 'package:core_audio/testing.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('poner un sonido muestra el bloque y de noche la vista sobria', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(
        AppLayout.screenWidth,
        AppLayout.screenHeight + 80,
      )
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ExampleWorld world = ExampleWorld(
      playback: InMemoryAudioPlayback(),
      tickEvery: null,
    );
    await world.start();

    await tester.pumpWidget(AmbientSoundsExampleApp(world: world));
    await tester.pumpAndSettle();
    expect(find.byType(AppSoundTile), findsNWidgets(8));
    expect(find.byType(AppStatusBlock), findsNothing);

    await tester.tap(find.text('Lluvia'));
    await tester.pumpAndSettle();
    expect(find.text('30 min'), findsOneWidget);

    await tester.tap(find.text('Noche'));
    await tester.pumpAndSettle();
    expect(find.text('Cambiar sonido'), findsOneWidget);
    await world.plugin.dispose();
  });
}
