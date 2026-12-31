import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:language_domain/language_domain.dart';
import 'package:language_domain/testing.dart';
import 'package:plugin_language/plugin_language.dart';
import 'package:plugin_language/src/presentation/language_names.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';

/// El plugin con el idioma guardado en memoria.
class Harness {
  Harness({String? saved}) : repository = InMemoryLanguagePreferenceRepository(languageCode: saved);

  final ServiceLocator locator = ServiceLocator();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  final InMemoryLanguagePreferenceRepository repository;
  late final LanguagePlugin plugin = LanguagePlugin(locator: locator, localization: localization);

  Future<void> start({String system = 'es'}) async {
    localization.setLanguage(system);
    locator.registerSingleton<LanguagePreferenceRepository>(repository);
    await plugin.initialize();
  }

  /// Monta la pantalla del idioma a 891 × 411 sobre una de inicio.
  Future<GoRouter> pump(WidgetTester tester, {bool onTop = true}) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      initialLocation: onTop ? '/' : LanguageRoutes.base,
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (BuildContext context, GoRouterState state) => const Scaffold(body: Text('inicio'))),
        ...plugin.routes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    if (onTop) {
      unawaited(router.push<void>(LanguageRoutes.base));
    }
    await tester.pumpAndSettle();
    return router;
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
    'LanguagePlugin',
    create: () async {
      harness = Harness();
      await harness.start();
      return harness.plugin;
    },
    change: (SettingsSummaryQuery query) => harness.plugin.choose('en'),
  );

  group('al iniciarse', () {
    test('pone el idioma guardado', () async {
      harness = Harness(saved: 'en');
      await harness.start();

      expect(harness.localization.languageCode.value, 'en');
    });

    test('sin idioma guardado deja el del sistema', () async {
      harness = Harness();
      await harness.start(system: 'en');

      expect(harness.localization.languageCode.value, 'en');
    });

    test('un idioma guardado que Alba ya no tiene deja el del sistema', () async {
      harness = Harness(saved: 'ca');
      await harness.start();

      expect(harness.localization.languageCode.value, 'es');
    });
  });

  group('pantalla (08.4)', () {
    testWidgets('los idiomas de Alba, con el actual marcado, y la nota', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);

      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Cambia al momento, también los días y los meses del reloj.'), findsOneWidget);
      expect(tester.widget<AppSavedChip>(find.widgetWithText(AppSavedChip, 'Español')).selected, isTrue);
      expect(tester.widget<AppSavedChip>(find.widgetWithText(AppSavedChip, 'English')).selected, isFalse);
    });

    testWidgets('elegir otro lo cambia al momento y lo guarda', (WidgetTester tester) async {
      harness = Harness();
      await harness.start();
      await harness.pump(tester);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(harness.localization.languageCode.value, 'en');
      expect(await harness.repository.get(), 'en');
      expect(tester.widget<AppSavedChip>(find.widgetWithText(AppSavedChip, 'English')).selected, isTrue);
      expect(find.text('Language'), findsOneWidget);
    });

    testWidgets('volver regresa a la pantalla de debajo', (WidgetTester tester) async {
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

  group('LanguagePlugin', () {
    test('se describe, registra el resumen y sus textos se pueden sustituir', () async {
      harness = Harness();
      await harness.start();

      expect(harness.plugin.id, 'language');
      expect(harness.plugin.version, '0.1.0');
      expect(harness.plugin.nameKey, 'language.name');
      expect(harness.plugin.descriptionKey, 'language.description');
      expect(harness.plugin.icon, AppIcons.languages.iconData);
      expect(await harness.plugin.isAvailable(), isTrue);
      expect(harness.plugin, isNot(isA<HomePluginEntryRoute>()));
      expect(harness.locator.get<SettingsSummaryQuery>(instanceName: LanguageRoutes.base), same(harness.plugin));
      expect(await harness.plugin.watchSettingsSummary().first, const SettingsSummary('Español'));
      expect(harness.localization.translate('language.title'), 'Idioma');

      harness.localization.overrideTranslations('language', 'es', <String, Object?>{
        'language': <String, Object?>{'title': 'Lengua'},
      });
      expect(harness.localization.translate('language.title'), 'Lengua');
      harness.localization.overrideTranslations('language', 'es', <String, Object?>{});
    });

    test('un idioma que no conoce se nombra con su código', () async {
      harness = Harness();
      await harness.start();

      expect(LanguageNames.of('fr'), 'fr');
      expect(LanguageNames.of('en'), 'English');
    });

    test('sin localización usa la de siempre', () async {
      harness = Harness();
      final LanguagePlugin plugin = LanguagePlugin(locator: harness.locator);
      plugin.registerLocalization();

      expect(LocalizationCoordinator.instance.translate('language.back'), 'Volver');
    });
  });
}
