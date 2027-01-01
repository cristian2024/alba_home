import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:core_di/core_di.dart';
import 'package:core_ui/core_ui.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plugin_time_format/plugin_time_format.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';
import 'package:time_format/time_format.dart';
import 'package:time_format_domain/testing.dart';
import 'package:time_format_domain/time_format_domain.dart';

/// El plugin con el formato guardado en memoria.
class Harness {
  Harness([TimeFormat? saved])
    : repository = InMemoryTimeFormatRepository(saved);

  final ServiceLocator locator = ServiceLocator();
  final LocalizationCoordinator localization = LocalizationCoordinator();
  final TimeFormatCoordinator timeFormat = TimeFormatCoordinator();
  final InMemoryTimeFormatRepository repository;
  late final TimeFormatPlugin plugin = TimeFormatPlugin(
    locator: locator,
    localization: localization,
    timeFormat: timeFormat,
  );

  String get sample => timeFormat.formatter.text(18, 30);

  Future<void> start() async {
    localization.setLanguage('es');
    locator.registerSingleton<TimeFormatRepository>(repository);
    await plugin.initialize();
  }

  /// Monta la pantalla a 891 × 411 sobre una de inicio.
  Future<void> pump(WidgetTester tester, {bool onTop = true}) async {
    tester.view
      ..physicalSize = const Size(AppLayout.screenWidth, AppLayout.screenHeight)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GoRouter router = GoRouter(
      initialLocation: onTop ? '/' : TimeFormatRoutes.base,
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Text('inicio')),
        ),
        ...plugin.routes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    if (onTop) {
      unawaited(router.push<void>(TimeFormatRoutes.base));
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
    'TimeFormatPlugin',
    create: () async {
      harness = Harness();
      await harness.start();
      return harness.plugin;
    },
    change: (SettingsSummaryQuery query) =>
        harness.plugin.choose(TimeFormat.hours12),
  );

  test('sin nada guardado, 24 horas', () async {
    harness = Harness();
    await harness.start();
    expect(harness.sample, '18:30');
  });

  test('pone el guardado y traduce «p. m.» al cambiar de idioma', () async {
    harness = Harness(TimeFormat.hours12);
    await harness.start();
    expect(harness.sample, '6:30\u00A0p. m.');

    harness.localization.setLanguage('en');
    expect(harness.sample, '6:30\u00A0PM');
    expect(
      await harness.plugin.watchSettingsSummary().first,
      const SettingsSummary('12-hour'),
    );
  });

  testWidgets('elegir 12 horas lo cambia al momento y lo guarda', (
    WidgetTester tester,
  ) async {
    harness = Harness();
    await harness.start();
    await harness.pump(tester);
    bool isSelected(String label) => tester
        .widget<AppTimeFormatCard>(
          find.widgetWithText(AppTimeFormatCard, label),
        )
        .selected;
    expect(isSelected('24 horas'), isTrue);

    await tester.tap(find.text('12 horas'));
    await tester.pumpAndSettle();

    expect(isSelected('12 horas'), isTrue);
    expect(isSelected('24 horas'), isFalse);
    expect(harness.sample, '6:30\u00A0p. m.');
    expect(await harness.repository.get(), TimeFormat.hours12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('volver regresa, también sin pantalla debajo', (
    WidgetTester tester,
  ) async {
    harness = Harness();
    await harness.start();
    for (final bool onTop in <bool>[true, false]) {
      await harness.pump(tester, onTop: onTop);
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('inicio'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  test('se describe y registra su resumen', () async {
    harness = Harness();
    await harness.start();
    final TimeFormatPlugin plugin = harness.plugin;

    expect(plugin.id, 'time_format');
    expect(plugin.version, '0.1.0');
    expect(plugin.nameKey, 'timeFormat.name');
    expect(plugin.descriptionKey, 'timeFormat.description');
    expect(plugin.icon, AppIcons.clock.iconData);
    expect(await plugin.isAvailable(), isTrue);
    expect(plugin, isNot(isA<HomePluginEntryRoute>()));
    expect(
      harness.locator.get<SettingsSummaryQuery>(
        instanceName: TimeFormatRoutes.base,
      ),
      same(plugin),
    );
    expect(
      await plugin.watchSettingsSummary().first,
      const SettingsSummary('24 horas'),
    );

    harness.localization.overrideTranslations(
      TimeFormatPlugin.pluginId,
      'es',
      <String, Object?>{
        'timeFormat': <String, Object?>{'title': 'Horas'},
      },
    );
    expect(harness.localization.translate('timeFormat.title'), 'Horas');
    harness.localization.overrideTranslations(
      TimeFormatPlugin.pluginId,
      'es',
      <String, Object?>{},
    );
  });
}
