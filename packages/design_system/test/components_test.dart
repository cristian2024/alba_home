import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump.dart';

void main() {
  group('AppPressable', () {
    testWidgets('cambia al color pulsado mientras se pulsa y llama a onTap', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await pumpOnDevice(
        tester,
        AppPressable(
          onTap: () => taps++,
          color: AppColors.amber400,
          pressedColor: AppColors.amber600,
          semanticLabel: 'Botón',
          child: const SizedBox(width: 100, height: 72),
        ),
      );
      final Finder pressable = find.byType(AppPressable);
      expect(backgroundOf(tester, pressable), AppColors.amber400);

      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(pressable),
      );
      await tester.pump();
      expect(backgroundOf(tester, pressable), AppColors.amber600);

      await gesture.up();
      await tester.pump();
      expect(backgroundOf(tester, pressable), AppColors.amber400);
      expect(taps, 1);
    });

    testWidgets('sin onTap queda atenuada y se anuncia desactivada', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpOnDevice(
        tester,
        const AppPressable(
          onTap: null,
          semanticLabel: 'Apagado',
          child: SizedBox(width: 100, height: 72),
        ),
      );

      expect(
        tester.widget<Opacity>(find.byType(Opacity)).opacity,
        AppOpacity.disabled,
      );
      expect(
        tester.getSemantics(find.byType(AppPressable)),
        matchesSemantics(
          label: 'Apagado',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('con teclado muestra el anillo de foco y se activa con Intro', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await pumpOnDevice(
        tester,
        AppPressable(
          onTap: () => taps++,
          semanticLabel: 'Foco',
          child: const SizedBox(width: 100, height: 72),
        ),
      );
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final Iterable<DecoratedBox> rings = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .where(
            (DecoratedBox box) => box.position == DecorationPosition.foreground,
          );
      expect(rings, isNotEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 1);
    });
  });

  group('botones', () {
    testWidgets(
      'AppButton dibuja todas las variantes en los dos tamaños y anuncia su texto',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int taps = 0;
        await pumpOnDevice(
          tester,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final AppButtonVariant variant in AppButtonVariant.values)
                for (final AppButtonSize size in AppButtonSize.values)
                  AppButton(
                    label: '${variant.name}-${size.name}',
                    icon: AppIcons.plus,
                    variant: variant,
                    size: size,
                    onPressed: () => taps++,
                  ),
            ],
          ),
        );

        expect(
          tester
              .getSize(find.widgetWithText(AppButton, 'primary-large'))
              .height,
          AppSizes.controlLarge,
        );
        expect(
          tester
              .getSize(find.widgetWithText(AppButton, 'primary-standard'))
              .height,
          AppSizes.controlMedium,
        );
        await tester.tap(find.text('danger-large'));
        expect(taps, 1);
        expect(find.bySemanticsLabel('night-standard'), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets(
      'los botones hacen una onda al pulsar, cambian de fondo y siguen funcionando',
      (WidgetTester tester) async {
        int taps = 0;
        await pumpOnDevice(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppButton(label: 'Posponer', onPressed: () => taps++),
              AppIconButton(
                icon: AppIcons.pause,
                semanticLabel: 'Pausar',
                onPressed: () => taps++,
              ),
            ],
          ),
        );
        final Finder button = find.byType(AppButton);
        final InkWell ink = tester.widget<InkWell>(
          find.descendant(of: button, matching: find.byType(InkWell)),
        );
        expect(
          ink.splashColor,
          AppThemeColors.light.textOnBrand.withValues(
            alpha: AppButtonColors.splashOpacity,
          ),
        );
        expect(
          find.descendant(
            of: find.byType(AppIconButton),
            matching: find.byType(InkWell),
          ),
          findsOneWidget,
        );

        final TestGesture gesture = await tester.startGesture(
          tester.getCenter(button),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          backgroundOf(tester, button),
          AppThemeColors.light.actionPrimaryPressed,
        );
        final RenderObject inkLayer = tester.renderObject(
          find.descendant(of: button, matching: find.byType(Material)).first,
        );
        expect(inkLayer, paints..circle());
        await gesture.up();
        await tester.pumpAndSettle();
        expect(
          backgroundOf(tester, button),
          AppThemeColors.light.actionPrimaryDefault,
        );

        await tester.tap(find.bySemanticsLabel('Pausar'));
        expect(taps, 2);
      },
    );

    testWidgets('la onda es corta: a los 300 ms ya no queda nada pintado', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        AppButton(label: 'Posponer', onPressed: () {}),
      );
      final Finder button = find.byType(AppButton);

      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 20));
      final RenderObject material = tester.renderObject(
        find.descendant(of: button, matching: find.byType(Material)).first,
      );
      expect(material, paints..circle());

      await tester.pump(const Duration(milliseconds: 300));
      expect(material, isNot(paints..circle()));
    });

    testWidgets(
      'la onda se recorta a la forma del botón, también en los redondos',
      (WidgetTester tester) async {
        await pumpOnDevice(
          tester,
          AppIconButton(
            icon: AppIcons.pause,
            semanticLabel: 'Pausar',
            onPressed: () {},
          ),
        );
        final Finder button = find.byType(AppIconButton);

        await tester.startGesture(tester.getCenter(button));
        await tester.pump(const Duration(milliseconds: 60));
        final RenderObject material = tester.renderObject(
          find.descendant(of: button, matching: find.byType(Material)).first,
        );
        expect(
          material,
          paints
            ..clipPath()
            ..circle(),
        );
      },
    );

    test('AppQuickRipple tarda en total menos de 300 ms', () {
      final Duration total =
          AppQuickRipple.radiusDuration + AppQuickRipple.fadeOutDuration;

      expect(total, lessThan(const Duration(milliseconds: 300)));
      expect(AppButtonColors.splashOpacity, lessThanOrEqualTo(0.12));
    });

    testWidgets('un botón desactivado no hace onda', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const AppButton(label: 'Posponer', onPressed: null),
      );

      expect(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
    });

    testWidgets('las fichas y filas no hacen onda', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        AppSavedChip(label: 'Pasta', duration: '10 min', onTap: () {}),
      );

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('AppButton usa semanticLabel con el nombre del objeto', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpOnDevice(
        tester,
        AppButton(
          label: 'Detener',
          semanticLabel: 'Detener Pasta',
          onPressed: () {},
        ),
      );

      expect(find.bySemanticsLabel('Detener Pasta'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('AppIconButton mide 72 o 48 y anuncia lo que hace', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpOnDevice(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIconButton(
              icon: AppIcons.pause,
              semanticLabel: 'Pausar Pasta',
              onPressed: () {},
            ),
            AppIconButton(
              icon: AppIcons.x,
              semanticLabel: 'Detener Pasta',
              size: AppButtonSize.standard,
              variant: AppButtonVariant.ghost,
              onPressed: () {},
            ),
          ],
        ),
      );

      expect(
        tester.getSize(find.bySemanticsLabel('Pausar Pasta')),
        const Size(72, 72),
      );
      expect(
        tester.getSize(find.bySemanticsLabel('Detener Pasta')),
        const Size(48, 48),
      );
      semantics.dispose();
    });
  });

  group('reloj y estados', () {
    for (final MapEntry<String, ThemeData> theme in allThemes.entries) {
      testWidgets('AppClockTime, bloques y cápsulas en tema ${theme.key}', (
        WidgetTester tester,
      ) async {
        await pumpOnDevice(
          tester,
          SingleChildScrollView(
            child: Column(
              children: <Widget>[
                for (final AppClockSize size in AppClockSize.values)
                  AppClockTime('07:41', size: size),
                for (final AppTone tone in AppTone.values)
                  Wrap(
                    children: <Widget>[
                      for (final AppUrgency urgency
                          in AppUrgency.values) ...<Widget>[
                        AppStatusBlock(
                          icon: AppIcons.alarm,
                          value: '6:30',
                          label: 'Alarma',
                          tone: tone,
                          urgency: urgency,
                        ),
                        AppStatusCapsule(
                          icon: AppIcons.batteryLow,
                          label: '18 %',
                          tone: tone,
                          urgency: urgency,
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          theme: theme.value,
        );

        expect(find.text('07:41'), findsNWidgets(AppClockSize.values.length));
        expect(
          tester.getSize(find.byType(AppStatusBlock).first),
          const Size(140, 120),
        );
        expect(tester.getSize(find.byType(AppStatusCapsule).first).height, 60);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('AppClockTime usa el estilo y el color de su tamaño y tono', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const Column(
          children: <Widget>[
            AppClockTime('22:05', tone: AppTone.night),
            AppClockTime('09:00', size: AppClockSize.small, dimmed: true),
            AppClockTime(
              '08:24',
              size: AppClockSize.medium,
              tone: AppTone.photo,
              semanticLabel: 'ocho y veinticuatro',
            ),
          ],
        ),
      );

      final TextStyle night = tester.widget<Text>(find.text('22:05')).style!;
      expect(night.fontSize, 205);
      expect(night.color, AppNightColors.textPrimary);
      expect(
        tester.widget<Text>(find.text('09:00')).style!.color,
        AppThemeColors.light.textTertiary,
      );
      expect(
        tester.widget<Text>(find.text('08:24')).style!.color,
        AppThemeColors.light.textOnPhoto,
      );
      expect(find.bySemanticsLabel('ocho y veinticuatro'), findsOneWidget);
    });

    testWidgets('AppStatusColors elige los colores de Penpot', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await pumpOnDevice(
        tester,
        Builder(
          builder: (BuildContext inner) {
            context = inner;
            return const SizedBox();
          },
        ),
      );
      final AppThemeColors theme = AppThemeColors.light;

      expect(
        AppStatusColors.of(
          context,
          AppTone.surface,
          AppUrgency.warning,
        ).capsuleBorder,
        theme.borderWarning,
      );
      expect(
        AppStatusColors.of(context, AppTone.photo, AppUrgency.warning).icon,
        theme.statusWarning,
      );
      expect(
        AppStatusColors.of(
          context,
          AppTone.photo,
          AppUrgency.urgent,
        ).blockBackground,
        theme.actionDangerDefault,
      );
      expect(
        AppStatusColors.of(context, AppTone.night, AppUrgency.urgent).text,
        AppNightColors.textAlert,
      );
      expect(
        AppStatusColors.of(
          context,
          AppTone.surface,
          AppUrgency.normal,
        ).blockBackground,
        isNull,
      );
    });

    testWidgets('una cápsula con onTap es un botón', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await pumpOnDevice(
        tester,
        AppStatusCapsule(
          icon: AppIcons.timer,
          label: 'Pasta · lista',
          onTap: () => taps++,
        ),
      );

      await tester.tap(find.text('Pasta · lista'));
      expect(taps, 1);
    });

    testWidgets(
      'AppStatusBlock crece una línea con un nombre largo y lo corta en la segunda',
      (WidgetTester tester) async {
        Future<Size> sizeWith(String label, {int maxLabelLines = 2}) async {
          await pumpOnDevice(
            tester,
            AppStatusBlock(
              icon: AppIcons.calendar,
              value: '21:00',
              label: label,
              maxLabelLines: maxLabelLines,
            ),
          );
          return tester.getSize(find.byType(AppStatusBlock));
        }

        final double line =
            AppTypography.label.fontSize! * AppTypography.label.height!;
        final Size twoLines = Size(
          AppStatusBlock.width,
          AppStatusBlock.height + line,
        );
        const String long =
            'Recoger el paquete de la oficina de correos antes de que cierre';

        expect(
          await sizeWith('Cena'),
          const Size(AppStatusBlock.width, AppStatusBlock.height),
        );
        expect(await sizeWith('Cena con los primos'), twoLines);
        expect(await sizeWith(long), twoLines);
        expect(
          await sizeWith(long, maxLabelLines: 1),
          const Size(AppStatusBlock.width, AppStatusBlock.height),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('AppStatusBlock se lee como etiqueta y valor', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpOnDevice(
        tester,
        const AppStatusBlock(
          icon: AppIcons.alarm,
          value: '6:30',
          label: 'Alarma',
        ),
      );

      expect(find.bySemanticsLabel('Alarma, 6:30'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('AppModeDots alarga el punto actual', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const Column(
          children: <Widget>[
            AppModeDots(count: 3, index: 1),
            AppModeDots(count: 3, index: 0, tone: AppTone.photo),
            AppModeDots(count: 3, index: 2, tone: AppTone.night),
          ],
        ),
      );

      expect(tester.getSize(find.byType(AppModeDots).first), const Size(56, 8));
    });
  });

  group('controles', () {
    testWidgets('AppSwitch cambia de valor y se anuncia como interruptor', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      bool? changed;
      await pumpOnDevice(
        tester,
        AppSwitch(
          value: false,
          semanticLabel: 'Fotos de fondo',
          onChanged: (bool value) => changed = value,
        ),
      );

      expect(tester.getSize(find.byType(AppSwitch)), const Size(72, 48));
      expect(
        tester.getSemantics(find.byType(AppSwitch)),
        isSemantics(label: 'Fotos de fondo', isButton: true, isToggled: false),
      );
      await tester.tap(find.byType(AppSwitch));
      expect(changed, isTrue);
      semantics.dispose();
    });

    testWidgets('AppDayToggle y AppSavedChip cambian al tocarlos', (
      WidgetTester tester,
    ) async {
      bool? day;
      int chips = 0;
      await pumpOnDevice(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppDayToggle(
              label: 'Lun',
              semanticLabel: 'Lunes',
              selected: true,
              onChanged: (bool value) => day = value,
            ),
            const AppDayToggle(label: 'Mar', selected: false, onChanged: null),
            AppSavedChip(
              label: 'Huevo pasado',
              duration: '7 min',
              onTap: () => chips++,
            ),
            AppSavedChip(
              label: 'Pasta',
              duration: '10 min',
              selected: true,
              onTap: () => chips++,
            ),
          ],
        ),
      );

      await tester.tap(find.text('Lun'));
      await tester.tap(find.text('Pasta'));
      expect(day, isFalse);
      expect(chips, 1);
      expect(
        tester.getSize(find.byType(AppDayToggle).first),
        const Size(64, 64),
      );
    });

    testWidgets('AppStepper sube, baja y desactiva el botón en el límite', (
      WidgetTester tester,
    ) async {
      int value = 0;
      await pumpOnDevice(
        tester,
        AppStepper(
          value: '20 %',
          decrementLabel: 'Bajar',
          incrementLabel: 'Subir',
          onDecrement: null,
          onIncrement: () => value++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Subir'));
      await tester.tap(find.bySemanticsLabel('Bajar'));
      expect(value, 1);
      expect(find.text('20 %'), findsOneWidget);
    });

    testWidgets(
      'AppWheelPicker cambia al arrastrar y con las acciones del lector',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int selected = 6;
        await pumpOnDevice(
          tester,
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) =>
                AppWheelPicker(
                  values: <String>[
                    for (int i = 0; i < 60; i++) i.toString().padLeft(2, '0'),
                  ],
                  selectedIndex: selected,
                  semanticLabel: 'Minutos',
                  onChanged: (int index) => setState(() => selected = index),
                ),
          ),
        );

        expect(
          tester.widget<Text>(find.text('06')).style!.fontSize,
          AppTypography.clockMedium.fontSize,
        );
        await tester.drag(
          find.byType(AppWheelPicker),
          const Offset(0, -AppWheelPicker.itemExtent),
        );
        await tester.pumpAndSettle();
        expect(selected, 7);

        tester.semantics.performAction(
          find.semantics.byLabel('Minutos'),
          SemanticsAction.decrease,
        );
        await tester.pumpAndSettle();
        expect(selected, 6);
        semantics.dispose();
      },
    );

    testWidgets('AppWheelPicker en bucle pasa del último al primero', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      int selected = 2;
      await pumpOnDevice(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) =>
              AppWheelPicker(
                values: const <String>['0', '1', '2'],
                selectedIndex: selected,
                semanticLabel: 'Horas',
                loop: true,
                tone: AppTone.night,
                onChanged: (int index) => setState(() => selected = index),
              ),
        ),
      );

      tester.semantics.performAction(
        find.semantics.byLabel('Horas'),
        SemanticsAction.increase,
      );
      await tester.pumpAndSettle();
      expect(selected, 0);
      semantics.dispose();
    });
  });

  group('filas y tarjetas', () {
    testWidgets(
      'AppSettingsRow navega, muestra valor o interruptor, y avisa en ocre',
      (WidgetTester tester) async {
        int taps = 0;
        bool? photos;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: Column(
              children: <Widget>[
                AppSettingsRow(
                  icon: AppIcons.moon,
                  title: 'Horario de noche',
                  subtitle: '22:30 a 6:45',
                  onTap: () => taps++,
                ),
                AppSettingsRow(
                  icon: AppIcons.languages,
                  title: 'Idioma',
                  value: 'Español',
                  onTap: () => taps++,
                ),
                AppSettingsRow(
                  icon: AppIcons.images,
                  title: 'Fotos de fondo',
                  switchValue: true,
                  onSwitchChanged: (bool value) => photos = value,
                ),
                AppSettingsRow(
                  icon: AppIcons.shieldAlert,
                  title: 'Que Huawei no cierre Alba',
                  subtitle: 'Pendiente',
                  attention: true,
                  onTap: () => taps++,
                ),
                AppSettingsField(
                  label: 'Nombre',
                  value: 'Trabajo',
                  onTap: () => taps++,
                ),
              ],
            ),
          ),
        );

        await tester.tap(find.text('Horario de noche'));
        await tester.tap(find.text('Español'));
        await tester.tap(find.text('Fotos de fondo'));
        await tester.tap(find.text('Trabajo'));
        expect(taps, 3);
        expect(photos, isFalse);
        expect(tester.getSize(find.byType(AppSettingsRow).first).height, 80);
        expect(
          backgroundOf(tester, find.byType(AppSettingsRow).last),
          AppThemeColors.light.bgWarningSubtle,
        );
      },
    );

    testWidgets(
      'AppSettingsRow con control propio: la fila no se pulsa y el control sí',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int steps = 0;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: AppSettingsRow(
              icon: AppIcons.batteryLow,
              title: 'Batería baja',
              subtitle: 'Aviso para enchufar el cargador',
              trailing: AppStepper(
                value: '20 %',
                decrementLabel: 'Bajar',
                incrementLabel: 'Subir',
                onDecrement: () => steps--,
                onIncrement: () => steps++,
              ),
            ),
          ),
        );

        await tester.tap(find.text('Batería baja'));
        await tester.tap(find.bySemanticsLabel('Subir'));
        expect(steps, 1);
        expect(find.byType(AppPressable), findsNWidgets(2));
        expect(tester.getSize(find.byType(AppSettingsRow)).height, 80);
        expect(
          tester.getTopRight(find.byType(AppSettingsRow)).dx -
              tester.getTopRight(find.byType(AppStepper)).dx,
          AppSpacing.s400,
        );
        semantics.dispose();
      },
    );

    testWidgets(
      'AppAlarmRow: la fila y el interruptor son controles distintos',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int opened = 0;
        bool? enabled;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: AppAlarmRow(
              time: '06:30',
              label: 'Trabajo',
              detail: 'Lun a vie',
              enabled: true,
              onTap: () => opened++,
              onEnabledChanged: (bool value) => enabled = value,
            ),
          ),
        );

        await tester.tap(find.text('06:30'));
        await tester.tap(find.byType(AppSwitch));
        expect(opened, 1);
        expect(enabled, isFalse);
        expect(
          find.bySemanticsLabel('06:30, Trabajo, Lun a vie'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Trabajo'), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets('AppAlarmRow desactivada atenúa la hora', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        SizedBox(
          width: 827,
          child: AppAlarmRow(
            time: '09:00',
            label: 'Fin de semana',
            detail: 'Sáb y dom',
            enabled: false,
            onTap: () {},
            onEnabledChanged: (bool value) {},
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.text('09:00')).style!.color,
        AppThemeColors.light.textTertiary,
      );
    });

    testWidgets(
      'AppAlarmRow bloqueada: detalle en rojo y escudo en lugar del interruptor',
      (WidgetTester tester) async {
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: AppAlarmRow(
              time: '06:30',
              label: 'Trabajo',
              detail: 'Lun a vie · bloqueada por Android',
              enabled: true,
              blocked: true,
              onTap: () {},
              onEnabledChanged: (bool value) {},
            ),
          ),
        );

        expect(find.byType(AppSwitch), findsNothing);
        expect(
          tester.widget<AppIcon>(find.byType(AppIcon)).icon,
          AppIcons.shieldAlert,
        );
        expect(
          tester
              .widget<Text>(find.text('Lun a vie · bloqueada por Android'))
              .style!
              .color,
          AppThemeColors.light.textDanger,
        );
      },
    );

    testWidgets('AppToneScope da el tono a lo de debajo; sin él, superficie', (
      WidgetTester tester,
    ) async {
      late AppTone inside;
      late AppTone outside;
      await pumpOnDevice(
        tester,
        Column(
          children: <Widget>[
            Builder(
              builder: (BuildContext context) {
                outside = AppToneScope.of(context);
                return const SizedBox();
              },
            ),
            AppToneScope(
              tone: AppTone.night,
              child: Builder(
                builder: (BuildContext context) {
                  inside = AppToneScope.of(context);
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      );

      expect(outside, AppTone.surface);
      expect(inside, AppTone.night);
      expect(
        const AppToneScope(
          tone: AppTone.night,
          child: SizedBox(),
        ).updateShouldNotify(
          const AppToneScope(tone: AppTone.surface, child: SizedBox()),
        ),
        isTrue,
      );
    });

    testWidgets('AppSoundTile en superficie y de noche, seleccionado o no', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await pumpOnDevice(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppSoundTile(
              icon: AppIcons.rain,
              name: 'Lluvia',
              detail: 'Reproduciendo',
              selected: true,
              onTap: () => taps++,
            ),
            AppSoundTile(
              icon: AppIcons.waves,
              name: 'Olas',
              detail: 'Mar en calma',
              onTap: () => taps++,
            ),
            AppSoundTile(
              icon: AppIcons.fan,
              name: 'Ventilador',
              detail: 'Zumbido',
              tone: AppTone.night,
              onTap: () => taps++,
            ),
            AppSoundTile(
              icon: AppIcons.noise,
              name: 'Ruido',
              detail: 'Reproduciendo',
              tone: AppTone.night,
              selected: true,
              onTap: () => taps++,
            ),
          ],
        ),
      );

      await tester.tap(find.text('Olas'));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(AppSoundTile).first),
        const Size(196, 156),
      );
      expect(
        backgroundOf(tester, find.byType(AppSoundTile).first),
        AppThemeColors.light.bgBrandSubtle,
      );
      expect(
        backgroundOf(tester, find.byType(AppSoundTile).last),
        AppNightColors.bg,
      );
    });

    const AppTimerCardLabels labels = AppTimerCardLabels(
      addMinute: '1 min',
      addMinuteSemantic: 'Añadir 1 minuto a Pasta',
      pauseSemantic: 'Pausar Pasta',
      resumeSemantic: 'Reanudar Pasta',
      dismissSemantic: 'Listo, Pasta',
      stopSemantic: 'Detener Pasta',
      undo: 'Deshacer',
      undoSemantic: 'Deshacer, Pasta',
    );

    testWidgets('AppTimerCard en marcha: pausa, +1 min y detener', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final List<String> actions = <String>[];
      await pumpOnDevice(
        tester,
        AppTimerCard(
          name: 'Pasta',
          statusLabel: 'Quedan 8 min',
          remaining: '08:24',
          progress: 0.7,
          status: AppTimerStatus.running,
          labels: labels,
          onAddMinute: () => actions.add('add'),
          onToggle: () => actions.add('toggle'),
          onStop: () => actions.add('stop'),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Añadir 1 minuto a Pasta'));
      await tester.tap(find.bySemanticsLabel('Pausar Pasta'));
      await tester.tap(find.bySemanticsLabel('Detener Pasta'));
      expect(actions, <String>['add', 'toggle', 'stop']);
      expect(tester.getSize(find.byType(AppTimerCard)), const Size(264, 268));
      expect(
        tester.getSize(find.bySemanticsLabel('Detener Pasta')),
        const Size(48, 48),
      );
      semantics.dispose();
    });

    testWidgets('AppTimerCard en pausa, terminado y detenido', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      int undo = 0;
      await pumpOnDevice(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppTimerCard(
              name: 'Huevos',
              statusLabel: 'En pausa',
              remaining: '03:10',
              progress: 0.45,
              status: AppTimerStatus.paused,
              labels: labels,
              onToggle: () {},
            ),
            AppTimerCard(
              name: 'Arroz',
              statusLabel: 'Listo',
              remaining: '00:00',
              progress: 1,
              status: AppTimerStatus.finished,
              labels: labels,
              onToggle: () {},
            ),
            AppTimerCard(
              name: 'Pasta',
              statusLabel: 'Detenido',
              remaining: '06:12',
              progress: 0.3,
              status: AppTimerStatus.stopped,
              labels: labels,
              undoCountdown: '5 s',
              onUndo: () => undo++,
            ),
          ],
        ),
      );

      expect(find.bySemanticsLabel('Reanudar Pasta'), findsOneWidget);
      expect(find.bySemanticsLabel('Listo, Pasta'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('03:10')).style!.color,
        AppThemeColors.light.textTertiary,
      );
      expect(
        tester.widget<Text>(find.text('00:00')).style!.color,
        AppThemeColors.light.textBrand,
      );
      expect(find.text('5 s'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      expect(undo, 1);
      semantics.dispose();
    });
  });

  group('avisos', () {
    for (final AppBannerVariant variant in AppBannerVariant.values) {
      testWidgets('AppAlertBanner ${variant.name}', (
        WidgetTester tester,
      ) async {
        int taps = 0;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: AppAlertBanner(
              icon: AppIcons.batteryLow,
              title: 'Batería baja · 18 %',
              message: 'Conecta el cargador.',
              actionLabel: 'Entendido',
              variant: variant,
              onAction: () => taps++,
            ),
          ),
          theme: variant == AppBannerVariant.night
              ? AppTheme.night
              : AppTheme.light,
        );

        await tester.tap(find.text('Entendido'));
        expect(taps, 1);
        expect(tester.getSize(find.byType(AppAlertBanner)).height, 96);
        final Rect banner = tester.getRect(find.byType(AppAlertBanner));
        final Rect button = tester.getRect(find.byType(AppButton));
        expect(banner.right - button.right, 12);
        expect(button.top - banner.top, 12);
      });
    }

    for (final AppFullScreenVariant variant in AppFullScreenVariant.values) {
      testWidgets(
        'AppFullScreenAlert ${variant.name} ocupa la pantalla con dos acciones',
        (WidgetTester tester) async {
          final List<String> actions = <String>[];
          tester.view
            ..physicalSize = const Size(
              AppLayout.screenWidth,
              AppLayout.screenHeight,
            )
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: AppFullScreenAlert(
                icon: AppIcons.timer,
                title: 'Pasta lista',
                subtitle: 'Temporizador de 12 min',
                variant: variant,
                secondary: AppAlertAction(
                  label: 'Añadir 1 min',
                  icon: AppIcons.plus,
                  onPressed: () => actions.add('add'),
                ),
                primary: AppAlertAction(
                  label: 'Detener',
                  icon: AppIcons.x,
                  onPressed: () => actions.add('stop'),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Añadir 1 min'));
          await tester.tap(find.text('Detener'));
          expect(actions, <String>['add', 'stop']);
          expect(
            tester.getSize(find.byType(AppFullScreenAlert)),
            const Size(891, 411),
          );
          expect(tester.takeException(), isNull);
          final AppButton primary = tester.widget<AppButton>(
            find.widgetWithText(AppButton, 'Detener'),
          );
          expect(
            primary.variant,
            variant == AppFullScreenVariant.night
                ? AppButtonVariant.nightPrimary
                : AppButtonVariant.primary,
          );
          final DefaultTextStyle base = tester.widget<DefaultTextStyle>(
            find
                .ancestor(
                  of: find.text('Pasta lista'),
                  matching: find.byType(DefaultTextStyle),
                )
                .first,
          );
          expect(base.style.decoration, isNot(TextDecoration.underline));
        },
      );
    }

    testWidgets(
      'AppFullScreenAlert: un subtítulo largo pasa a dos líneas de 701 como mucho',
      (WidgetTester tester) async {
        tester.view
          ..physicalSize = const Size(
            AppLayout.screenWidth,
            AppLayout.screenHeight,
          )
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const String subtitle =
            'Conecta el cargador: sin él, la alarma de las 6:30 no sonará. Te lo recuerdo al 3 %.';
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: AppFullScreenAlert(
              icon: AppIcons.batteryAlert,
              title: 'Batería crítica · 5 %',
              subtitle: subtitle,
              variant: AppFullScreenVariant.danger,
              primary: AppAlertAction(
                label: 'Entendido',
                icon: AppIcons.check,
                onPressed: () {},
              ),
            ),
          ),
        );

        final Size size = tester.getSize(find.text(subtitle));
        expect(size.width, lessThanOrEqualTo(AppFullScreenAlert.subtitleWidth));
        expect(size.height, 56);
      },
    );

    testWidgets('AppSavedChip sin duración no deja hueco a la derecha', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        Center(
          child: AppSavedChip(label: 'Campana', duration: '', onTap: () {}),
        ),
      );
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets(
      'AppWheelPicker agranda poco a poco el valor que llega al centro',
      (WidgetTester tester) async {
        int selected = 5;
        await pumpOnDevice(
          tester,
          Center(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) =>
                  AppWheelPicker(
                    values: <String>[
                      for (int i = 0; i < 24; i++) i.toString().padLeft(2, '0'),
                    ],
                    selectedIndex: selected,
                    semanticLabel: 'Horas',
                    loop: true,
                    onChanged: (int value) => setState(() => selected = value),
                  ),
            ),
          ),
        );
        double sizeOf(String value) =>
            tester.widget<Text>(find.text(value)).style!.fontSize!;
        expect(sizeOf('05'), AppTypography.clockMedium.fontSize);
        expect(sizeOf('06'), AppTypography.title.fontSize);

        final TestGesture gesture = await tester.startGesture(
          tester.getCenter(find.byType(AppWheelPicker)),
        );
        await gesture.moveBy(const Offset(0, -AppWheelPicker.itemExtent / 2));
        await tester.pump();
        expect(sizeOf('06'), greaterThan(AppTypography.title.fontSize!));
        expect(sizeOf('06'), lessThan(AppTypography.clockMedium.fontSize!));
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets('AppEmptyState con y sin acción', (WidgetTester tester) async {
      int taps = 0;
      await pumpOnDevice(
        tester,
        AppEmptyState(
          icon: AppIcons.folderOpen,
          title: 'La carpeta de fotos está vacía',
          message: 'Copia fotos por USB.',
          action: AppAlertAction(
            label: 'Cómo copiar fotos',
            icon: AppIcons.info,
            onPressed: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Cómo copiar fotos'));
      expect(taps, 1);
      expect(tester.getSize(find.byType(AppEmptyState)).width, 600);
      expect(
        tester.getSize(find.byType(AppButton)).height,
        AppSizes.controlMedium,
      );

      await pumpOnDevice(
        tester,
        AppEmptyState(
          icon: AppIcons.alarm,
          title: 'No hay alarmas',
          message: 'Crea una.',
          actionSize: AppButtonSize.large,
          action: AppAlertAction(
            label: 'Nueva alarma',
            icon: AppIcons.alarmPlus,
            onPressed: () {},
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(AppButton)).height,
        AppSizes.controlLarge,
      );
    });

    testWidgets('AppPhotoScrim es un degradado de 371 que no recibe toques', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const SizedBox(width: 891, height: 411, child: AppPhotoScrim()),
      );

      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(AppPhotoScrim),
                matching: find.byType(SizedBox),
              ),
            )
            .height,
        371,
      );
      expect(
        find.descendant(
          of: find.byType(AppPhotoScrim),
          matching: find.byType(IgnorePointer),
        ),
        findsOneWidget,
      );
    });

    testWidgets('AppPhotoScrim con otra opacidad en el tramo sólido', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const SizedBox(
          width: 891,
          height: 411,
          child: AppPhotoScrim(opacity: 0.85),
        ),
      );

      final DecoratedBox box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AppPhotoScrim),
          matching: find.byType(DecoratedBox),
        ),
      );
      final LinearGradient gradient =
          (box.decoration as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors.first.a, closeTo(0.85, 0.01));
      expect(gradient.colors[1].a, closeTo(0.85, 0.01));
    });

    testWidgets('el glifo de AlbaIcons se dibuja como un icono de Flutter', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(tester, Icon(AppIcons.alarm.iconData, size: 48));

      expect(tester.getSize(find.byType(Icon)), const Size(48, 48));
      expect(
        tester
            .widget<RichText>(
              find.descendant(
                of: find.byType(Icon),
                matching: find.byType(RichText),
              ),
            )
            .text
            .toPlainText(),
        String.fromCharCode(AppIcons.alarm.codepoint),
      );
    });

    testWidgets('AppIcon es decorativo sin etiqueta y una imagen con ella', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpOnDevice(
        tester,
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(AppIcons.sun),
            AppIcon(AppIcons.moon, size: 48, semanticLabel: 'Noche'),
          ],
        ),
      );

      expect(find.bySemanticsLabel('Noche'), findsOneWidget);
      expect(tester.getSize(find.byType(AppIcon).last), const Size(48, 48));
      semantics.dispose();
    });
  });

  group('Agenda', () {
    testWidgets('AppAgendaRow: la fila y el botón son controles separados', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      int opened = 0;
      int done = 0;
      await pumpOnDevice(
        tester,
        SizedBox(
          width: 827,
          child: AppAgendaRow(
            time: '20:00',
            icon: AppIcons.bell,
            name: 'Sacar la basura',
            detail: 'Miércoles y viernes',
            onTap: () => opened++,
            action: AppAlertAction(
              label: 'Hecho',
              icon: AppIcons.check,
              semanticLabel: 'Hecho, Sacar la basura',
              onPressed: () => done++,
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(AppAgendaRow)),
        const Size(827, AppAgendaRow.height),
      );
      final Rect row = tester.getRect(find.byType(AppAgendaRow));
      expect(tester.getRect(find.byType(AppButton)).right, row.right - 12);
      expect(
        tester.getTopLeft(find.text('Sacar la basura')).dx,
        row.left + 176,
      );
      await tester.tap(find.bySemanticsLabel('Hecho, Sacar la basura'));
      expect((opened, done), (0, 1));
      await tester.tap(
        find.bySemanticsLabel('20:00, Sacar la basura, Miércoles y viernes'),
      );
      expect((opened, done), (1, 1));
      semantics.dispose();
    });

    testWidgets(
      'AppAgendaRow pendiente va en ocre; hecha, hundida y sin atenuar',
      (WidgetTester tester) async {
        Future<void> pump(AppAgendaRowVariant variant, VoidCallback? onTap) =>
            pumpOnDevice(
              tester,
              SizedBox(
                width: 827,
                child: AppAgendaRow(
                  time: '09:00',
                  icon: AppIcons.bell,
                  name: 'Regar',
                  detail: 'Pendiente',
                  variant: variant,
                  onTap: onTap,
                ),
              ),
            );
        await pump(AppAgendaRowVariant.pending, () {});
        final AppThemeColors theme = AppThemeColors.of(
          tester.element(find.byType(AppAgendaRow)),
        );
        expect(
          tester.widget<Text>(find.text('09:00')).style?.color,
          theme.textWarning,
        );

        await pump(AppAgendaRowVariant.done, null);
        expect(
          tester.widget<Text>(find.text('Regar')).style?.color,
          theme.textSecondary,
        );
        expect(find.byType(Opacity), findsNothing);
        expect(find.byType(AppPressable), findsNothing);
      },
    );

    testWidgets(
      'AppAgendaRow que no se pulsa: el lector separa su botón de la fila',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int undone = 0;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 827,
            child: AppAgendaRow(
              time: '09:00',
              icon: AppIcons.check,
              name: 'Regar',
              detail: 'Hecho',
              variant: AppAgendaRowVariant.done,
              onTap: null,
              action: AppAlertAction(
                label: 'Deshacer',
                icon: AppIcons.repeat,
                onPressed: () => undone++,
              ),
            ),
          ),
        );
        await tester.tap(find.bySemanticsLabel('Deshacer'));
        expect(undone, 1);
        semantics.dispose();
      },
    );

    testWidgets(
      'AppCalendarDay: el elegido va en ámbar y uno pasado no se toca',
      (WidgetTester tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        int taps = 0;
        await pumpOnDevice(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppCalendarDay(
                day: 17,
                semanticLabel: 'Martes 17',
                onTap: null,
              ),
              AppCalendarDay(
                day: 18,
                semanticLabel: 'Miércoles 18',
                isToday: true,
                onTap: () => taps++,
              ),
              AppCalendarDay(
                day: 20,
                semanticLabel: 'Viernes 20',
                selected: true,
                onTap: () => taps++,
              ),
            ],
          ),
        );
        final AppThemeColors theme = AppThemeColors.of(
          tester.element(find.byType(Row).first),
        );

        expect(
          tester.getSize(find.byType(AppCalendarDay).first),
          const Size(48, 48),
        );
        expect(
          tester.widget<Text>(find.text('17')).style?.color,
          theme.textTertiary,
        );
        expect(
          tester.widget<Text>(find.text('18')).style?.color,
          theme.textBrand,
        );
        expect(
          tester.widget<Text>(find.text('20')).style?.color,
          theme.textOnBrand,
        );
        await tester.tap(
          find.bySemanticsLabel('Martes 17'),
          warnIfMissed: false,
        );
        expect(taps, 0);
        await tester.tap(find.bySemanticsLabel('Miércoles 18'));
        expect(taps, 1);
        semantics.dispose();
      },
    );

    testWidgets('AppSegmentedControl avisa del tramo tocado', (
      WidgetTester tester,
    ) async {
      int? chosen;
      await pumpOnDevice(
        tester,
        AppSegmentedControl(
          labels: const <String>['Recordatorio', 'Evento'],
          selectedIndex: 0,
          onChanged: (int index) => chosen = index,
        ),
      );

      expect(
        tester.getSize(find.byType(AppSegmentedControl)),
        const Size(320, 48),
      );
      await tester.tap(find.text('Evento'));
      expect(chosen, 1);
    });

    testWidgets(
      'AppSwitchField cambia al tocarlo entero y AppTimeField se abre',
      (WidgetTester tester) async {
        final List<bool> changes = <bool>[];
        int opened = 0;
        await pumpOnDevice(
          tester,
          SizedBox(
            width: 368,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppSwitchField(
                  label: 'Todo el día',
                  detail: 'Detalle',
                  value: false,
                  onChanged: changes.add,
                ),
                AppTimeField(
                  label: 'Empieza',
                  time: '15:00',
                  onTap: () => opened++,
                ),
              ],
            ),
          ),
        );

        await tester.tap(find.text('Todo el día'));
        await tester.tap(find.byType(AppSwitch));
        expect(changes, <bool>[true, true]);
        await tester.tap(find.text('15:00'));
        expect(opened, 1);
        expect(tester.getSize(find.byType(AppTimeField)), const Size(368, 72));
      },
    );

    testWidgets(
      'AppFullScreenAlert admite un título de dos líneas sin desbordar',
      (WidgetTester tester) async {
        await pumpOnDevice(
          tester,
          SizedBox(
            width: AppLayout.screenWidth,
            height: AppLayout.screenHeight,
            child: AppFullScreenAlert(
              icon: AppIcons.bellRing,
              title:
                  'Llevar los papeles del coche al taller y recoger el paquete de la vecina del 3',
              subtitle: 'Recordatorio de las 20:00',
              primary: AppAlertAction(label: 'Hecho', onPressed: () {}),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('registerDesignSystemLicenses añade Inter y Lucide', (
    WidgetTester tester,
  ) async {
    registerDesignSystemLicenses();
    final List<LicenseEntry> entries =
        await tester.runAsync(() => LicenseRegistry.licenses.toList()) ??
        <LicenseEntry>[];

    final Iterable<String> packages = entries.expand(
      (LicenseEntry entry) => entry.packages,
    );
    expect(packages, contains('design_system'));
  });
}
