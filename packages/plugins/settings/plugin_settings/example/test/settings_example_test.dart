import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_settings/plugin_settings.dart';
import 'package:settings_example/main.dart';

void main() {
  testWidgets('las ocho secciones abren su pantalla de muestra y se vuelve', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final SettingsPlugin plugin = SettingsPlugin(
      links: <SettingsLink>[
        for (final SettingsSection section in SettingsSection.values)
          SettingsLink(section: section, route: '/sample/${section.name}'),
      ],
    );
    await plugin.initialize();

    await tester.pumpWidget(SettingsExampleApp(plugin: plugin));
    await tester.pumpAndSettle();
    expect(
      find.byType(AppSettingsRow),
      findsNWidgets(SettingsSection.values.length),
    );

    await tester.tap(find.text('Fotos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver de photos'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
  });
}
