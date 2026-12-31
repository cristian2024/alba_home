import 'package:core_di/core_di.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huawei_guide_android/huawei_guide_android.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:huawei_guide_example/main.dart';
import 'package:huawei_guide_shared_preferences/huawei_guide_shared_preferences.dart';
import 'package:plugin_huawei_guide/plugin_huawei_guide.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('la fila pendiente abre la guía y «Ya lo hice» la marca', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    final ServiceLocator locator = ServiceLocator();
    await const HuaweiGuideSharedPreferences().register(locator);
    await const HuaweiGuideAndroidModule().register(locator);
    final HuaweiGuidePlugin plugin = HuaweiGuidePlugin(locator: locator);
    await tester.runAsync(plugin.initialize);

    await tester.pumpWidget(HuaweiGuideExampleApp(plugin: plugin));
    await tester.pumpAndSettle();
    expect(find.text('Pendiente · recomendado'), findsOneWidget);

    await tester.tap(find.text('Que Huawei no cierre Alba'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya lo hice'));
    await tester.pumpAndSettle();

    expect(find.text('Hecho'), findsOneWidget);
    expect(await tester.runAsync(() => locator.get<HuaweiGuideRepository>().isDone()), isTrue);
    await tester.runAsync(plugin.dispose);
  });
}
