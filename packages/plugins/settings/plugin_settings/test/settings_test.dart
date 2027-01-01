import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_settings/plugin_settings.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';

const List<SettingsLink> alarmsAndPhotos = <SettingsLink>[
  SettingsLink(section: SettingsSection.photos, route: '/photos'),
  SettingsLink(section: SettingsSection.alarms, route: '/alarm'),
];

/// Monta los ajustes a 891 × 411 sobre una pantalla de inicio.
Future<GoRouter> pumpSettings(
  WidgetTester tester,
  SettingsPlugin plugin, {
  bool onTop = true,
}) async {
  tester.view
    ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await plugin.initialize();
  final GoRouter router = GoRouter(
    initialLocation: onTop ? '/' : SettingsRoutes.base,
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const Scaffold(body: Text('inicio')),
      ),
      for (final String route in <String>['/alarm', '/photos'])
        GoRoute(
          path: route,
          builder: (BuildContext context, GoRouterState state) =>
              Scaffold(body: Text(route)),
        ),
      ...plugin.routes,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
  if (onTop) {
    unawaited(router.push<void>(SettingsRoutes.base));
  }
  await tester.pumpAndSettle();
  return router;
}

void main() {
  late LocalizationCoordinator localization;

  setUp(() => localization = LocalizationCoordinator());

  testWidgets(
    'con alarmas y fotos, una fila en cada columna en el orden de Penpot',
    (WidgetTester tester) async {
      await pumpSettings(
        tester,
        SettingsPlugin(links: alarmsAndPhotos, localization: localization),
      );

      expect(find.text('Ajustes'), findsOneWidget);
      final Offset alarms = tester.getTopLeft(
        find.widgetWithText(AppSettingsRow, 'Alarmas'),
      );
      final Offset photos = tester.getTopLeft(
        find.widgetWithText(AppSettingsRow, 'Fotos'),
      );
      expect(alarms, const Offset(AppLayout.margin, 88));
      expect(photos.dy, alarms.dy);
      expect(photos.dx, greaterThan(AppLayout.screenWidth / 2));
    },
  );

  testWidgets(
    'las siete secciones van por filas y la última asoma, así que se desliza',
    (WidgetTester tester) async {
      await pumpSettings(
        tester,
        SettingsPlugin(
          localization: localization,
          links: <SettingsLink>[
            for (final SettingsSection section
                in SettingsSection.values.reversed)
              SettingsLink(section: section, route: '/alarm'),
          ],
        ),
      );

      Offset at(String title) =>
          tester.getTopLeft(find.widgetWithText(AppSettingsRow, title));
      const List<String> left = <String>[
        'Que Huawei no cierre Alba',
        'Alarmas',
        'Horario de noche',
        'Idioma',
      ];
      const List<String> right = <String>[
        'Avisos de batería',
        'Agenda',
        'Fotos',
      ];
      for (int row = 0; row < left.length; row++) {
        expect(at(left[row]), Offset(AppLayout.margin, 88 + 96.0 * row));
      }
      for (int row = 0; row < right.length; row++) {
        expect(at(right[row]).dx, greaterThan(AppLayout.screenWidth / 2));
        expect(at(right[row]).dy, 88 + 96.0 * row);
      }

      await tester.drag(find.text('Fotos'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.widgetWithText(AppSettingsRow, 'Idioma')).dy,
        lessThan(AppLayout.screenHeight),
      );
    },
  );

  testWidgets('cada fila lleva el resumen que publica su plugin y lo sigue', (
    WidgetTester tester,
  ) async {
    final ServiceLocator locator = ServiceLocator();
    final InMemorySettingsSummaryQuery alarms = InMemorySettingsSummaryQuery(
      const SettingsSummary('2 activas'),
    );
    locator.registerSingleton<SettingsSummaryQuery>(
      alarms,
      instanceName: '/alarm',
    );
    addTearDown(alarms.close);
    await pumpSettings(
      tester,
      SettingsPlugin(
        links: alarmsAndPhotos,
        locator: locator,
        localization: localization,
      ),
    );

    expect(
      tester
          .widget<AppSettingsRow>(
            find.widgetWithText(AppSettingsRow, 'Alarmas'),
          )
          .subtitle,
      '2 activas',
    );
    expect(
      tester
          .widget<AppSettingsRow>(find.widgetWithText(AppSettingsRow, 'Fotos'))
          .subtitle,
      isNull,
    );

    alarms.summary = const SettingsSummary('Pendiente', attention: true);
    await tester.pump();
    await tester.pump();
    final AppSettingsRow row = tester.widget<AppSettingsRow>(
      find.widgetWithText(AppSettingsRow, 'Alarmas'),
    );
    expect(row.subtitle, 'Pendiente');
    expect(row.attention, isTrue);
  });

  testWidgets('una fila abre su pantalla encima y cerrar vuelve', (
    WidgetTester tester,
  ) async {
    await pumpSettings(
      tester,
      SettingsPlugin(links: alarmsAndPhotos, localization: localization),
    );

    await tester.tap(find.text('Fotos'));
    await tester.pumpAndSettle();
    expect(find.text('/photos'), findsOneWidget);

    Navigator.of(tester.element(find.text('/photos'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('inicio'), findsOneWidget);
  });

  testWidgets('con openRoute la app decide cómo se abre', (
    WidgetTester tester,
  ) async {
    final List<String> opened = <String>[];
    await pumpSettings(
      tester,
      SettingsPlugin(
        links: alarmsAndPhotos,
        localization: localization,
        openRoute: (BuildContext context, String route) => opened.add(route),
      ),
    );

    await tester.tap(find.text('Fotos'));
    await tester.pumpAndSettle();
    expect(opened, <String>['/photos']);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('sin pantalla a la que volver, cerrar va a la de salida', (
    WidgetTester tester,
  ) async {
    await pumpSettings(
      tester,
      SettingsPlugin(links: alarmsAndPhotos, localization: localization),
      onTop: false,
    );

    await tester.tap(find.bySemanticsLabel('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('inicio'), findsOneWidget);
  });

  test('se describe y sus textos se pueden sustituir', () async {
    final SettingsPlugin plugin = SettingsPlugin(
      links: alarmsAndPhotos,
      localization: localization,
    );
    await plugin.initialize();

    expect(plugin.id, 'settings');
    expect(plugin.version, '0.2.2');
    expect(plugin.entryRoute, '/settings');
    expect(plugin.nameKey, 'settings.name');
    expect(plugin.descriptionKey, 'settings.description');
    expect(plugin.icon, AppIcons.settings.iconData);
    expect(plugin, isA<HomePluginEntryRoute>());
    expect(await plugin.isAvailable(), isTrue);
    expect(localization.translate('settings.title'), 'Ajustes');

    localization.overrideTranslations('settings', 'es', <String, Object?>{
      'settings': <String, Object?>{'title': 'Opciones'},
    });
    expect(localization.translate('settings.title'), 'Opciones');
    localization.overrideTranslations('settings', 'es', <String, Object?>{});
    await plugin.dispose();
  });

  test('sin localización usa la de siempre', () async {
    await SettingsPlugin(links: alarmsAndPhotos).initialize();

    expect(
      LocalizationCoordinator.instance.translate('settings.close'),
      'Cerrar',
    );
  });
}
