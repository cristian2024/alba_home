import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_settings/plugin_settings.dart';

/// Ejemplo del plugin de ajustes: el índice con las seis secciones de Penpot
/// y, detrás de cada fila, una pantalla de muestra.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerDesignSystemLicenses();
  final SettingsPlugin plugin = SettingsPlugin(
    links: <SettingsLink>[
      for (final SettingsSection section in SettingsSection.values)
        SettingsLink(section: section, route: '/sample/${section.name}'),
    ],
  );
  await plugin.initialize();
  runApp(SettingsExampleApp(plugin: plugin));
}

class SettingsExampleApp extends StatefulWidget {
  const SettingsExampleApp({super.key, required this.plugin});

  final SettingsPlugin plugin;

  @override
  State<SettingsExampleApp> createState() => _SettingsExampleAppState();
}

class _SettingsExampleAppState extends State<SettingsExampleApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: SettingsRoutes.base,
    routes: <RouteBase>[
      ...widget.plugin.routes,
      GoRoute(
        path: '/sample/:section',
        builder: (BuildContext context, GoRouterState state) => _SampleScreen(section: state.pathParameters['section']!),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Ajustes',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        localizationsDelegates: LocalizationCoordinator.localizationsDelegates,
        supportedLocales: LocalizationCoordinator.supportedLocales,
        routerConfig: _router,
        builder: (BuildContext context, Widget? child) => AppViewport(child: child ?? const SizedBox.shrink()),
      );
}

/// Lo que abriría la fila de [section].
class _SampleScreen extends StatelessWidget {
  const _SampleScreen({required this.section});

  final String section;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: AppButton(
            label: 'Volver de $section',
            icon: AppIcons.chevronLeft,
            onPressed: () => context.pop(),
          ),
        ),
      );
}
