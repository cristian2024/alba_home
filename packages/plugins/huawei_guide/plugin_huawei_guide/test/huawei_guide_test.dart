import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:huawei_guide_domain/huawei_guide_domain.dart';
import 'package:huawei_guide_domain/testing.dart';
import 'package:plugin_huawei_guide/plugin_huawei_guide.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';

/// El plugin con la guía y los ajustes de EMUI en memoria.
class Harness {
  Harness({bool done = false, bool opens = true})
      : repository = InMemoryHuaweiGuideRepository(done: done),
        settings = InMemoryAppLaunchSettings(opens: opens);

  final ServiceLocator locator = ServiceLocator();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  final InMemoryHuaweiGuideRepository repository;
  final InMemoryAppLaunchSettings settings;
  late final HuaweiGuidePlugin plugin = HuaweiGuidePlugin(locator: locator, localization: localization);

  Future<void> start() async {
    locator
      ..registerSingleton<HuaweiGuideRepository>(repository)
      ..registerSingleton<AppLaunchSettings>(settings);
    await plugin.initialize();
  }

  /// Monta la guía a 891 × 411 sobre una pantalla de inicio.
  Future<void> pump(WidgetTester tester, {bool onTop = true}) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      initialLocation: onTop ? '/' : HuaweiGuideRoutes.base,
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (BuildContext context, GoRouterState state) => const Scaffold(body: Text('inicio'))),
        ...plugin.routes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.dark, routerConfig: router));
    if (onTop) {
      unawaited(router.push<void>(HuaweiGuideRoutes.base));
    }
    await tester.pumpAndSettle();
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await locator.reset();
  }
}

void main() {
  late Harness harness;

  tearDown(() => harness.dispose());

  settingsSummaryQueryContract(
    'HuaweiGuidePlugin',
    create: () async {
      harness = Harness();
      await harness.start();
      return harness.plugin;
    },
    change: (SettingsSummaryQuery query) => harness.plugin.setDone(true),
  );

  group('pantalla (08.5)', () {
    testWidgets('el porqué, abrir ajustes, el estado y los cuatro pasos', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);

      expect(find.text('Que Huawei no cierre Alba'), findsOneWidget);
      expect(find.textContaining('EMUI cierra las apps'), findsOneWidget);
      expect(find.text('Abrir ajustes'), findsOneWidget);
      expect(find.text('Sin comprobar'), findsOneWidget);
      expect(find.text('Ya lo hice'), findsOneWidget);
      expect(find.bySemanticsLabel('Paso 1: Batería › Inicio de aplicaciones.'), findsOneWidget);
      expect(find.bySemanticsLabel('Paso 4: Vuelve aquí y pulsa «Ya lo hice».'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Abrir ajustes')).dx, lessThan(AppLayout.screenWidth / 2));
      expect(tester.getTopLeft(find.ancestor(of: find.text('1'), matching: find.byType(Container)).first).dx, 400);
    });

    testWidgets('abrir ajustes abre la pantalla de EMUI', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);

      await tester.tap(find.text('Abrir ajustes'));
      await tester.pump();
      expect(harness.settings.openCount, 1);
      expect(find.text('Este teléfono no tiene esa pantalla de ajustes.'), findsNothing);
    });

    testWidgets('si el teléfono no tiene la pantalla, lo dice', (WidgetTester tester) async {
      harness = Harness(opens: false);
      await harness.start();
      await harness.pump(tester);

      await tester.tap(find.text('Abrir ajustes'));
      await tester.pumpAndSettle();
      expect(find.text('Este teléfono no tiene esa pantalla de ajustes.'), findsOneWidget);
    });

    testWidgets('«Ya lo hice» la marca como hecha, lo guarda y se puede deshacer', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);

      await tester.tap(find.bySemanticsLabel('Ya desactivé «Gestionar automáticamente» para Alba'));
      await tester.pumpAndSettle();
      expect(find.text('Hecho'), findsOneWidget);
      expect(await harness.repository.isDone(), isTrue);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(find.text('Sin comprobar'), findsOneWidget);
      expect(await harness.repository.isDone(), isFalse);
    });

    testWidgets('volver regresa a la pantalla de debajo o a la de salida', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('sin pantalla a la que volver, va a la de salida', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester, onTop: false);
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('inicio'), findsOneWidget);
    });
  });

  group('HuaweiGuidePlugin', () {
    test('pendiente: el resumen pide atención; hecha, no', () async {
      harness = Harness();
      await harness.start();

      expect(harness.locator.get<SettingsSummaryQuery>(instanceName: HuaweiGuideRoutes.base), same(harness.plugin));
      expect(await harness.plugin.watchSettingsSummary().first, const SettingsSummary('Pendiente · recomendado', attention: true));
      await harness.plugin.setDone(true);
      expect(await harness.plugin.watchSettingsSummary().first, const SettingsSummary('Hecho'));
    });

    test('al iniciarse lee si ya estaba hecha', () async {
      harness = Harness(done: true);
      await harness.start();

      expect(harness.plugin.done.value, isTrue);
    });

    test('se describe y sus textos se pueden sustituir', () async {
      harness = Harness();
      await harness.start();

      expect(harness.plugin.id, 'huawei_guide');
      expect(harness.plugin.version, '0.1.0');
      expect(harness.plugin.nameKey, 'huawei.name');
      expect(harness.plugin.descriptionKey, 'huawei.description');
      expect(harness.plugin.icon, AppIcons.shieldAlert.iconData);
      expect(await harness.plugin.isAvailable(), isTrue);
      expect(harness.plugin, isNot(isA<HomePluginEntryRoute>()));
      expect(harness.localization.translate('huawei.done'), 'Hecho');

      harness.localization.overrideTranslations('huawei_guide', 'es', <String, Object?>{
        'huawei': <String, Object?>{'done': 'Listo'},
      });
      expect(harness.localization.translate('huawei.done'), 'Listo');
      harness.localization.overrideTranslations('huawei_guide', 'es', <String, Object?>{});
    });

    test('sin localización usa la de siempre', () async {
      harness = Harness();
      HuaweiGuidePlugin(locator: harness.locator).registerLocalization();

      expect(LocalizationCoordinator.instance.translate('huawei.back'), 'Volver');
    });
  });
}
