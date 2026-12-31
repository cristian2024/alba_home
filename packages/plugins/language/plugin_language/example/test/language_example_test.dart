import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:language_domain/language_domain.dart';
import 'package:language_example/main.dart';
import 'package:language_shared_preferences/language_shared_preferences.dart';
import 'package:plugin_language/plugin_language.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('la fila abre el idioma, elegir English lo cambia y lo guarda', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    final ServiceLocator locator = ServiceLocator();
    final LocalizationCoordinator localization = LocalizationCoordinator();
    await const LanguageSharedPreferences().register(locator);
    final LanguagePlugin plugin = LanguagePlugin(locator: locator, localization: localization);
    await tester.runAsync(plugin.initialize);

    await tester.pumpWidget(LanguageExampleApp(plugin: plugin, localization: localization));
    await tester.pumpAndSettle();
    expect(find.text('Español'), findsOneWidget);

    await tester.tap(find.text('Idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(localization.languageCode.value, 'en');
    expect(await tester.runAsync(() => locator.get<LanguagePreferenceRepository>().get()), 'en');
    await tester.runAsync(plugin.dispose);
  });
}
