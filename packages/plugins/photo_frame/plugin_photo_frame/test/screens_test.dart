import 'package:core_contracts/core_contracts.dart';
import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_photo_source/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_utils/core_utils.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:settings_contract/settings_contract.dart';
import 'package:settings_contract/testing.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';
import 'package:photo_frame_domain/testing.dart';
import 'package:plugin_photo_frame/plugin_photo_frame.dart';
import 'package:plugin_photo_frame/src/domain/photo_frame_service.dart';
import 'package:plugin_photo_frame/src/presentation/common/photo_frame_cubit.dart';
import 'package:plugin_photo_frame/src/presentation/common/photo_frame_format.dart';
import 'package:plugin_photo_frame/src/presentation/photos/photo_frame_screen.dart';

import 'helpers/harness.dart';

void main() {
  late Harness harness;

  Future<void> startWith(WidgetTester tester, Harness value) async {
    harness = value;
    await tester.runAsync(harness.start);
    addTearDown(() => tester.runAsync(harness.dispose));
  }

  group('sin permiso (06.3)', () {
    testWidgets('explica qué pasa y «Dar permiso» lleva a la carpeta', (WidgetTester tester) async {
      await startWith(tester, Harness(access: PhotoAccess.denied));
      await harness.pump(tester, PhotoFrameRoutes.base);

      expect(find.text('Alba no puede ver tus fotos'), findsOneWidget);
      expect(find.text('Sin permiso para leer Alba › Fotos, el reloj usa un fondo liso.'), findsOneWidget);

      await tester.tap(find.text('Dar permiso'));
      await tester.pumpAndSettle();

      expect(harness.source.requests, 1);
      expect(find.text('Copia tus fotos por USB'), findsOneWidget);
    });

    testWidgets('«Ahora no» sale de Fotos', (WidgetTester tester) async {
      await startWith(tester, Harness(access: PhotoAccess.denied));
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('al volver a la app con el permiso dado, se ve la carpeta', (WidgetTester tester) async {
      await startWith(tester, Harness(access: PhotoAccess.blocked, photos: const <String>['a.jpg']));
      await harness.pump(tester, PhotoFrameRoutes.base);
      expect(find.text('Alba no puede ver tus fotos'), findsOneWidget);

      harness.source.currentAccess = PhotoAccess.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('1 foto en Alba › Fotos'), findsOneWidget);
    });
  });

  group('carpeta vacía (06.1)', () {
    testWidgets('los cuatro pasos para copiar por USB y el estado', (WidgetTester tester) async {
      await startWith(tester, Harness());
      await harness.pump(tester, PhotoFrameRoutes.base);

      expect(find.text('Fotos'), findsOneWidget);
      expect(find.text('La carpeta está vacía'), findsOneWidget);
      expect(find.text('Copia tus fotos por USB'), findsOneWidget);
      expect(find.text('Buscando fotos nuevas en Alba › Fotos…'), findsOneWidget);
      for (final String number in <String>['1', '2', '3', '4']) {
        expect(find.text(number), findsOneWidget);
      }
      expect(find.bySemanticsLabel('Paso 2: En el aviso del teléfono, elige «Transferir archivos».'), findsOneWidget);
    });

    testWidgets('al llegar fotos, pasa a los ajustes', (WidgetTester tester) async {
      await startWith(tester, Harness());
      await harness.pump(tester, PhotoFrameRoutes.base);

      // El servicio arrancó fuera del reloj simulado: escucha la carpeta ahí.
      await tester.runAsync(() async {
        harness.source.put('playa.jpg', noon);
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();

      expect(find.text('1 foto en Alba › Fotos'), findsOneWidget);
    });

    testWidgets('volver sale de Fotos', (WidgetTester tester) async {
      await startWith(tester, Harness());
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('inicio'), findsOneWidget);
    });

    testWidgets('sin pantalla a la que volver, va a la de salida', (WidgetTester tester) async {
      await startWith(tester, Harness());
      final GoRouter router = await harness.pump(tester, PhotoFrameRoutes.base, onTop: false);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
    });
  });

  group('presentación (06.2)', () {
    const List<String> photos = <String>['a.jpg', 'b.jpg', 'c.jpg'];

    testWidgets('el resumen y los tres ajustes de Penpot', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.base);

      expect(find.text('3 fotos en Alba › Fotos'), findsOneWidget);
      expect(find.text('Cambiar de foto'), findsOneWidget);
      expect(find.text('Cada 5 min'), findsOneWidget);
      expect(find.text('Orden'), findsOneWidget);
      expect(find.text('Al azar'), findsOneWidget);
      expect(find.text('Mostrar fotos'), findsOneWidget);
      expect(find.text('Solo de día. De noche, el reloj va sobre negro'), findsOneWidget);
    });

    testWidgets('el interruptor deja de mostrar las fotos en el reloj', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.byType(AppSwitch));
      await tester.pumpAndSettle();

      expect((await tester.runAsync(harness.repository.getSettings))!.showPhotos, isFalse);
      expect(
        await tester.runAsync(() => harness.locator.get<CurrentPhotoQuery>().watchCurrentPhoto().first),
        isNull,
      );
    });

    testWidgets('elige el intervalo con fichas; se guarda y vuelve', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.text('Cambiar de foto'));
      await tester.pumpAndSettle();
      for (final String option in <String>['1 min', '5 min', '15 min', '30 min', '1 hora']) {
        expect(find.text(option), findsOneWidget);
      }
      expect(tester.widget<AppSavedChip>(find.widgetWithText(AppSavedChip, '5 min')).selected, isTrue);

      await tester.tap(find.text('15 min'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSavedChip>(find.widgetWithText(AppSavedChip, '15 min')).selected, isTrue);
      expect((await tester.runAsync(harness.repository.getSettings))!.interval, PhotoInterval.minutes15);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Cada 15 min'), findsOneWidget);
    });

    testWidgets('cada minuto y cada hora se dicen así', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos, settings: const PhotoFrameSettings(interval: PhotoInterval.minute1)));
      await harness.pump(tester, PhotoFrameRoutes.base);
      expect(find.text('Cada minuto'), findsOneWidget);

      await tester.tap(find.text('Cambiar de foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 hora'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Cada hora'), findsOneWidget);
    });

    testWidgets('elige el orden con fichas', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.text('Orden'));
      await tester.pumpAndSettle();
      expect(find.text('Por nombre'), findsOneWidget);
      expect(find.text('Más recientes primero'), findsOneWidget);

      await tester.tap(find.text('Más recientes primero'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('Más recientes primero'), findsOneWidget);
      expect((await tester.runAsync(harness.repository.getSettings))!.order, PhotoOrder.newestFirst);
    });

    testWidgets('las fichas sin pantalla a la que volver vuelven a Fotos', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.order, onTop: false);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('3 fotos en Alba › Fotos'), findsOneWidget);
    });

    testWidgets('de noche, con el tema de noche', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: photos));
      await harness.pump(tester, PhotoFrameRoutes.interval, night: true);

      expect(find.text('Cambiar de foto'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('abrir la carpeta', () {
    testWidgets('«Abrir carpeta» está en la carpeta vacía y en los ajustes', (WidgetTester tester) async {
      await startWith(tester, Harness());
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.text('Abrir carpeta'));
      await tester.pump();
      expect(harness.folder.openCount, 1);
      expect(find.bySemanticsLabel('Abrir Alba › Fotos en el gestor de archivos'), findsOneWidget);

      await tester.runAsync(() async {
        harness.source.put('a.jpg', noon);
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.text('1 foto en Alba › Fotos'), findsOneWidget);

      await tester.tap(find.text('Abrir carpeta'));
      await tester.pump();
      expect(harness.folder.openCount, 2);
      expect(find.text('No hay ninguna app para abrir la carpeta.'), findsNothing);
    });

    testWidgets('si ninguna app la abre, lo dice', (WidgetTester tester) async {
      await startWith(tester, Harness(photos: const <String>['a.jpg']));
      harness.folder.opens = false;
      await harness.pump(tester, PhotoFrameRoutes.base);

      await tester.tap(find.text('Abrir carpeta'));
      await tester.pumpAndSettle();

      expect(find.text('No hay ninguna app para abrir la carpeta.'), findsOneWidget);
    });

    testWidgets('sin PhotoFolder no se ofrece', (WidgetTester tester) async {
      await startWith(tester, Harness(withFolder: false));
      await harness.pump(tester, PhotoFrameRoutes.base);
      expect(find.text('Abrir carpeta'), findsNothing);
    });

    testWidgets('sin permiso no se ofrece', (WidgetTester tester) async {
      await startWith(tester, Harness(access: PhotoAccess.denied));
      await harness.pump(tester, PhotoFrameRoutes.base);
      expect(find.text('Abrir carpeta'), findsNothing);
    });
  });

  testWidgets('antes de leer la carpeta no muestra nada', (WidgetTester tester) async {
    final PhotoFrameService service = PhotoFrameService(
      source: InMemoryPhotoSource(),
      repository: InMemoryPhotoFrameRepository(),
      clock: FixedClock(noon),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<PhotoFrameCubit>(
          create: (BuildContext context) => PhotoFrameCubit(service),
          child: PhotoFrameScreen(onBack: () {}, onOpenInterval: () {}, onOpenOrder: () {}),
        ),
      ),
    );

    expect(find.byType(Text), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(service.dispose);
  });

  group('plugin', () {
    late Harness summarized;

    settingsSummaryQueryContract(
      'PhotoFramePlugin',
      create: () async {
        summarized = Harness(photos: const <String>['a.jpg']);
        await summarized.start();
        return summarized.plugin;
      },
      change: (SettingsSummaryQuery query) async {
        summarized.source.put('b.jpg', DateTime.utc(2026, 11, 9));
        await pumpEventQueue();
      },
      dispose: (SettingsSummaryQuery query) => summarized.dispose(),
    );

    test('resume en Ajustes cuántas fotos hay y cada cuánto cambian', () async {
      final Harness value = Harness(photos: const <String>['a.jpg', 'b.jpg']);
      await value.start();

      expect(value.locator.get<SettingsSummaryQuery>(instanceName: PhotoFrameRoutes.base), same(value.plugin));
      expect(await value.plugin.watchSettingsSummary().first, const SettingsSummary('2 fotos · cada 5 min'));
      await value.dispose();
    });

    test('el resumen dice si no hay permiso, si la carpeta está vacía o si no se muestran', () {
      String summary(PhotoFrameSnapshot snapshot) => PhotoFrameFormat.settingsSummary(snapshot).text;
      const PhotoFrameSnapshot one = PhotoFrameSnapshot(access: PhotoAccess.granted, photoCount: 1);

      expect(summary(const PhotoFrameSnapshot()), 'Sin permiso para verlas');
      expect(summary(const PhotoFrameSnapshot(access: PhotoAccess.granted)), 'La carpeta está vacía');
      expect(summary(one.copyWith(settings: const PhotoFrameSettings(showPhotos: false))), 'No se muestran');
      expect(summary(one), '1 foto · cada 5 min');
      expect(summary(one.copyWith(settings: const PhotoFrameSettings(interval: PhotoInterval.minute1))), '1 foto · cada minuto');
      expect(summary(one.copyWith(settings: const PhotoFrameSettings(interval: PhotoInterval.hour1))), '1 foto · cada hora');
    });

    test('se describe y registra la foto actual para el reloj', () async {
      final Harness value = Harness(photos: const <String>['a.jpg']);
      await value.start();

      expect(value.plugin.id, 'photo_frame');
      expect(value.plugin.version, '0.1.1');
      expect(value.plugin.entryRoute, '/photos');
      expect(value.plugin.nameKey, 'photos.name');
      expect(value.plugin.descriptionKey, 'photos.description');
      expect(value.plugin.icon, AppIcons.images.iconData);
      expect(await value.plugin.isAvailable(), isTrue);
      expect(value.plugin, isA<HomePluginEntryRoute>());
      expect((await value.locator.get<CurrentPhotoQuery>().watchCurrentPhoto().first)!.id, 'a.jpg');
      expect(value.localization.translate('photos.name'), 'Fotos');

      await value.dispose();
      expect(value.locator.hasScope(PhotoFramePlugin.pluginId), isFalse);
    });

    test('cambia de foto sola cada tickEvery', () async {
      final Harness value = Harness(photos: const <String>['a.jpg', 'b.jpg']);
      final PhotoFramePlugin plugin =
          PhotoFramePlugin(locator: value.locator, localization: value.localization, tickEvery: const Duration(milliseconds: 5));
      value.locator
        ..registerSingleton<PhotoSource>(value.source)
        ..registerSingleton<PhotoFrameRepository>(value.repository)
        ..registerSingleton<Clock>(value.clock);
      await plugin.initialize();
      final String first = (await value.locator.get<CurrentPhotoQuery>().watchCurrentPhoto().first)!.id;

      value.clock.advance(const Duration(minutes: 5));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect((await value.locator.get<CurrentPhotoQuery>().watchCurrentPhoto().first)!.id, isNot(first));
      await plugin.dispose();
      await plugin.dispose();
      await value.locator.reset();
      await value.source.close();
    });

    test('sin localización ni reloj usa los de siempre', () async {
      final Harness value = Harness();
      final PhotoFramePlugin plugin = PhotoFramePlugin(locator: value.locator);
      value.locator
        ..registerSingleton<PhotoSource>(value.source)
        ..registerSingleton<PhotoFrameRepository>(value.repository);
      await plugin.initialize();

      expect(LocalizationCoordinator.instance.translate('photos.title'), 'Fotos');
      await plugin.dispose();
      await value.locator.reset();
      await value.source.close();
    });

    test('las traducciones se pueden sustituir', () async {
      final Harness value = Harness();
      value.plugin.registerLocalization();
      value.localization.setLanguage('es');
      value.localization.overrideTranslations('photo_frame', 'es', <String, Object?>{
        'photos': <String, Object?>{'title': 'Mis fotos'},
      });

      expect(value.localization.translate('photos.title'), 'Mis fotos');
      value.localization.overrideTranslations('photo_frame', 'es', <String, Object?>{});
      await value.source.close();
    });
  });
}
