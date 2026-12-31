import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:huawei_guide_android/huawei_guide_android.dart';
import 'package:huawei_guide_shared_preferences/huawei_guide_shared_preferences.dart';
import 'package:plugin_huawei_guide/plugin_huawei_guide.dart';
import 'package:settings_contract/settings_contract.dart';

/// Ejemplo de la guía de Huawei: una fila como la de Ajustes, resaltada
/// mientras está pendiente, que abre la pantalla de 08.5. En un Huawei,
/// «Abrir ajustes» abre la pantalla de EMUI de verdad.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ServiceLocator locator = ServiceLocator();
  await const HuaweiGuideSharedPreferences().register(locator);
  await const HuaweiGuideAndroidModule().register(locator);
  final HuaweiGuidePlugin plugin = HuaweiGuidePlugin(locator: locator);
  await plugin.initialize();
  runApp(HuaweiGuideExampleApp(plugin: plugin));
}

class HuaweiGuideExampleApp extends StatefulWidget {
  const HuaweiGuideExampleApp({super.key, required this.plugin});

  final HuaweiGuidePlugin plugin;

  @override
  State<HuaweiGuideExampleApp> createState() => _HuaweiGuideExampleAppState();
}

class _HuaweiGuideExampleAppState extends State<HuaweiGuideExampleApp> {
  late final GoRouter _router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) => _HomeScreen(summary: widget.plugin),
      ),
      ...widget.plugin.routes,
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Guía de Huawei',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
        supportedLocales: LocalizationCoordinator.supportedLocales,
        routerConfig: _router,
        builder: (BuildContext context, Widget? child) => AppViewport(child: child ?? const SizedBox.shrink()),
      );
}

/// Lo que haría Ajustes: la fila de la guía con su resumen.
class _HomeScreen extends StatelessWidget {
  const _HomeScreen({required this.summary});

  final SettingsSummaryQuery summary;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: AppLayout.screenWidth / 2,
            child: StreamBuilder<SettingsSummary>(
              stream: summary.watchSettingsSummary(),
              builder: (BuildContext context, AsyncSnapshot<SettingsSummary> snapshot) => AppSettingsRow(
                icon: AppIcons.shieldAlert,
                title: 'Que Huawei no cierre Alba',
                subtitle: snapshot.data?.text,
                attention: snapshot.data?.attention ?? false,
                onTap: () => context.push(HuaweiGuideRoutes.base),
              ),
            ),
          ),
        ),
      );
}
