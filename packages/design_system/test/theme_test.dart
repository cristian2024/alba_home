import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los temas llevan sus colores semánticos y no tienen sombras', () {
    expect(AppTheme.light.extension<AppThemeColors>(), AppThemeColors.light);
    expect(AppTheme.dark.extension<AppThemeColors>(), AppThemeColors.dark);
    expect(
      AppTheme.light.scaffoldBackgroundColor,
      AppThemeColors.light.bgCanvas,
    );
    expect(AppTheme.dark.scaffoldBackgroundColor, AppThemeColors.dark.bgCanvas);
    expect(
      AppTheme.light.colorScheme.primary,
      AppThemeColors.light.actionPrimaryDefault,
    );
    expect(AppTheme.light.colorScheme.surfaceTint.a, 0);
    expect(AppTheme.light.splashFactory, NoSplash.splashFactory);
  });

  test('el tema de noche es ámbar sobre negro', () {
    expect(AppTheme.night.scaffoldBackgroundColor, AppNightColors.bg);
    expect(AppTheme.night.colorScheme.onSurface, AppNightColors.textPrimary);
    expect(
      AppTheme.night.textTheme.bodyMedium?.color,
      AppNightColors.textPrimary,
    );
    expect(AppTheme.night.iconTheme.color, AppNightColors.textPrimary);
  });

  test('el textTheme usa Inter del paquete y cifras tabulares', () {
    final TextStyle body = AppTheme.light.textTheme.bodyMedium!;

    expect(body.fontFamily, contains(AppTypography.fontFamily));
    expect(body.fontSize, AppTypography.body.fontSize);
    expect(body.fontFeatures, AppTypography.fontFeatures);
  });

  testWidgets('AppThemeColors.of usa el tema y, sin él, el claro', (
    WidgetTester tester,
  ) async {
    late AppThemeColors inDark;
    late AppThemeColors withoutTheme;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (BuildContext context) {
            inDark = AppThemeColors.of(context);
            return Theme(
              data: ThemeData(),
              child: Builder(
                builder: (BuildContext inner) {
                  withoutTheme = AppThemeColors.of(inner);
                  return const SizedBox();
                },
              ),
            );
          },
        ),
      ),
    );

    expect(inDark, AppThemeColors.dark);
    expect(withoutTheme, AppThemeColors.light);
  });

  test('copyWith y lerp de AppThemeColors', () {
    final AppThemeColors changed = AppThemeColors.light.copyWith(
      bgCanvas: AppColors.amber50,
    );

    expect(changed.bgCanvas, AppColors.amber50);
    expect(changed.textPrimary, AppThemeColors.light.textPrimary);
    expect(AppThemeColors.light.copyWith(), isNot(same(AppThemeColors.light)));
    expect(
      AppThemeColors.light.lerp(AppThemeColors.dark, 1).bgCanvas,
      AppThemeColors.dark.bgCanvas,
    );
    expect(AppThemeColors.light.lerp(null, 0.5), same(AppThemeColors.light));
  });

  group('AppViewport', () {
    test('el factor hace caber el diseño, entre 0,875 y 1', () {
      expect(AppViewport.factorFor(const Size(891, 411)), 1);
      expect(AppViewport.factorFor(const Size(1200, 600)), 1);
      expect(
        AppViewport.factorFor(const Size(810, 400)),
        closeTo(810 / 891, 1e-9),
      );
      expect(
        AppViewport.factorFor(const Size(891, 390)),
        closeTo(390 / 411, 1e-9),
      );
      expect(
        AppViewport.factorFor(const Size(750, 330)),
        AppViewport.minFactor,
      );
    });

    testWidgets('a tamaño de diseño no cambia nada', (
      WidgetTester tester,
    ) async {
      tester.view
        ..physicalSize = const Size(891, 411)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late Size seen;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(891, 411)),
          child: AppViewport(
            child: Builder(
              builder: (BuildContext context) {
                seen = MediaQuery.sizeOf(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      expect(seen, const Size(891, 411));
      expect(find.byType(Transform), findsNothing);
    });

    testWidgets(
      'en una pantalla pequeña lo de debajo ve más espacio y se dibuja encogido',
      (WidgetTester tester) async {
        tester.view
          ..physicalSize = const Size(780, 360)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        late MediaQueryData seen;
        int taps = 0;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(780, 360),
                padding: EdgeInsets.only(left: 30, top: 30),
                viewInsets: EdgeInsets.only(bottom: 140),
                devicePixelRatio: 3,
              ),
              child: AppViewport(
                child: Builder(
                  builder: (BuildContext context) {
                    seen = MediaQuery.of(context);
                    return Align(
                      alignment: Alignment.bottomRight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => taps++,
                        child: const SizedBox(width: 100, height: 100),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        expect(seen.size.width, closeTo(780 / 0.875, 1e-9));
        expect(seen.size.height, closeTo(360 / 0.875, 1e-9));
        expect(seen.padding.left, closeTo(30 / 0.875, 1e-9));
        expect(seen.viewInsets.bottom, closeTo(140 / 0.875, 1e-9));
        expect(seen.devicePixelRatio, closeTo(3 * 0.875, 1e-9));
        // El cuadro de 100 de la esquina se ve de 87,5 y sigue recibiendo toques.
        expect(tester.getSize(find.byType(SizedBox)).width, 100);
        await tester.tapAt(const Offset(780 - 40, 360 - 40));
        expect(taps, 1);
      },
    );
  });
}
