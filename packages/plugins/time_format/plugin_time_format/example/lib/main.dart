import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:time_format_shared_preferences/time_format_shared_preferences.dart';
import 'package:plugin_time_format/plugin_time_format.dart';
import 'package:settings_contract/settings_contract.dart';

/// Ejemplo del plugin del formato de hora: una fila como la de
/// Ajustes, con el formato actual, que abre la pantalla de 11.1. El elegido se guarda en
/// shared_preferences y vuelve al reabrir la app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final ServiceLocator locator = ServiceLocator();
  await const TimeFormatSharedPreferences().register(locator);
  final TimeFormatPlugin plugin = TimeFormatPlugin(locator: locator);
  await plugin.initialize();
  runApp(TimeFormatExampleApp(plugin: plugin));
}

class TimeFormatExampleApp extends StatefulWidget {
  const TimeFormatExampleApp({
    super.key,
    required this.plugin,
    this.localization,
  });

  final TimeFormatPlugin plugin;

  /// La del plugin; por defecto, la de siempre.
  final LocalizationCoordinator? localization;

  @override
  State<TimeFormatExampleApp> createState() => _TimeFormatExampleAppState();
}

class _TimeFormatExampleAppState extends State<TimeFormatExampleApp> {
  late final GoRouter _router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            _HomeScreen(summary: widget.plugin),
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
  Widget build(BuildContext context) {
    final LocalizationCoordinator localization =
        widget.localization ?? LocalizationCoordinator.instance;
    return LanguageScope(
      languageCode: localization.languageCode,
      child: MaterialApp.router(
        title: 'Formato de hora',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
        supportedLocales: LocalizationCoordinator.supportedLocales,
        routerConfig: _router,
        builder: (BuildContext context, Widget? child) =>
            AppViewport(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Lo que haría Ajustes: la fila del formato de hora con su resumen.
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
          builder:
              (BuildContext context, AsyncSnapshot<SettingsSummary> snapshot) =>
                  AppSettingsRow(
                    icon: AppIcons.clock,
                    title: 'Formato de hora',
                    subtitle: snapshot.data?.text,
                    onTap: () => context.push(TimeFormatRoutes.base),
                  ),
        ),
      ),
    ),
  );
}
