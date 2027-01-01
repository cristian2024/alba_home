import 'package:core_di/core_di.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_time_format/plugin_time_format.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:time_format_domain/time_format_domain.dart';
import 'package:time_format_example/main.dart';
import 'package:time_format_shared_preferences/time_format_shared_preferences.dart';

void main() {
  testWidgets('la fila abre el formato, elegir 12 horas lo guarda', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final ServiceLocator locator = ServiceLocator();
    await const TimeFormatSharedPreferences().register(locator);
    final TimeFormatPlugin plugin = TimeFormatPlugin(locator: locator);
    await tester.runAsync(plugin.initialize);

    await tester.pumpWidget(TimeFormatExampleApp(plugin: plugin));
    await tester.pumpAndSettle();
    expect(find.text('24 horas'), findsOneWidget);

    await tester.tap(find.text('Formato de hora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12 horas'));
    await tester.pumpAndSettle();

    expect(
      await tester.runAsync(() => locator.get<TimeFormatRepository>().get()),
      TimeFormat.hours12,
    );
    await tester.runAsync(plugin.dispose);
  });
}
