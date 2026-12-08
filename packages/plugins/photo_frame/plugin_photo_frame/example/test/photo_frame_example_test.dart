import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_frame_example/main.dart';

void main() {
  testWidgets('sin permiso pide darlo; con él, los ajustes y la foto del reloj', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight + 80)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final InMemoryPhotoSource source = InMemoryPhotoSource(access: PhotoAccess.denied)
      ..put('playa.jpg', DateTime.utc(2026, 11, 18));
    final ExampleWorld world = ExampleWorld(source: source, tickEvery: null);
    await tester.runAsync(world.start);

    await tester.pumpWidget(PhotoFrameExampleApp(world: world));
    await tester.pumpAndSettle();
    expect(find.text('Alba no puede ver tus fotos'), findsOneWidget);
    expect(find.text('El reloj, sin foto'), findsOneWidget);

    await tester.tap(find.text('Dar permiso'));
    await tester.pumpAndSettle();
    expect(find.text('1 foto en Alba › Fotos'), findsOneWidget);
    expect(find.text('El reloj, sobre playa.jpg'), findsOneWidget);

    await tester.tap(find.text('Noche'));
    await tester.pumpAndSettle();
    expect(find.text('Día'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await world.plugin.dispose();
      await world.locator.reset();
      await source.close();
    });
  });
}
