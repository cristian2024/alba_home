import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump.dart';

const String _pm = 'p. m.';
const AppDayPeriodLabels _periods = (am: 'a. m.', pm: _pm);

void main() {
  group('periodo de 12 horas', () {
    testWidgets('el bloque lo lleva junto al icono, sin crecer', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        const AppStatusBlock(
          icon: AppIcons.alarm,
          value: '12:45',
          period: _pm,
          label: 'Próxima alarma',
        ),
      );
      expect(
        tester.getSize(find.byType(AppStatusBlock)),
        const Size(AppStatusBlock.width, AppStatusBlock.height),
      );
      expect(
        tester.getCenter(find.text(_pm)).dy,
        tester.getCenter(find.byType(AppIcon)).dy,
      );
      expect(find.bySemanticsLabel('Próxima alarma, 12:45 p. m.'), findsOne);
    });

    testWidgets('la fila de alarma alinea los periodos en columna', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        Column(
          children: <Widget>[
            for (final String time in <String>['6:30', '12:45'])
              AppAlarmRow(
                time: time,
                period: _pm,
                label: 'Trabajo',
                detail: 'Cada día',
                enabled: true,
                onTap: () {},
                onEnabledChanged: (bool value) {},
              ),
          ],
        ),
      );
      final Finder periods = find.text(_pm);
      expect(
        tester.getTopLeft(periods.first).dx,
        tester.getTopLeft(periods.last).dx,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('con «Deshacer», ni se pulsa ni tiene interruptor', (
      WidgetTester tester,
    ) async {
      int undone = 0;
      await pumpOnDevice(
        tester,
        AppAlarmRow(
          time: '12:45',
          period: _pm,
          label: 'Trabajo',
          detail: 'Eliminada',
          enabled: true,
          onTap: null,
          onEnabledChanged: null,
          undo: AppAlertAction(
            label: 'Deshacer',
            icon: AppIcons.repeat,
            onPressed: () => undone++,
          ),
        ),
      );
      expect(find.byType(AppSwitch), findsNothing);
      await tester.tap(find.text('Deshacer'));
      expect(undone, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la fila de agenda lo lleva debajo y mide lo mismo', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        AppAgendaRow(
          time: '8:00',
          period: _pm,
          icon: AppIcons.bell,
          name: 'Basura',
          detail: 'Una vez',
          onTap: () {},
        ),
      );
      expect(
        tester.getTopLeft(find.text(_pm)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('8:00')).dy),
      );
      expect(
        tester.getSize(find.byType(AppAgendaRow)).height,
        AppAgendaRow.height,
      );
    });

    testWidgets('el campo de hora lo lee con las cifras', (
      WidgetTester tester,
    ) async {
      await pumpOnDevice(
        tester,
        AppTimeField(label: 'Empieza', time: '3:00', period: _pm, onTap: () {}),
      );
      expect(find.bySemanticsLabel('Empieza, 3:00 p. m.'), findsOne);
    });
  });

  group('AppTimeWheels', () {
    Future<List<int>> pump(
      WidgetTester tester, {
      required int hour,
      AppDayPeriodLabels? periods,
      Widget? footer,
    }) async {
      final List<int> hours = <int>[];
      int current = hour;
      await pumpOnDevice(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) =>
              AppTimeWheels(
                hour: current,
                minute: 30,
                hourLabel: 'Hora',
                minuteLabel: 'Minutos',
                periods: periods,
                footer: footer,
                onHourChanged: (int value) => setState(() {
                  hours.add(value);
                  current = value;
                }),
                onMinuteChanged: (int value) {},
              ),
        ),
      );
      return hours;
    }

    testWidgets('con 24 horas no hay selector y la hora lleva cero', (
      WidgetTester tester,
    ) async {
      await pump(tester, hour: 6, footer: const Text('pie'));
      expect(find.byType(AppSegmentedControl), findsNothing);
      expect(find.text('06'), findsOne);
      expect(find.text('pie'), findsOne);
      expect(
        tester.getSize(find.byType(AppTimeWheels)).width,
        AppTimeWheels.width,
      );
    });

    testWidgets('con 12 horas, cambiar la mitad del día deja el número', (
      WidgetTester tester,
    ) async {
      final List<int> hours = await pump(
        tester,
        hour: 6,
        periods: _periods,
        footer: const Text('pie'),
      );
      expect(find.text('6'), findsOne);

      await tester.tap(find.text(_pm));
      await tester.pumpAndSettle();
      expect(hours, <int>[18]);
      expect(find.text('6'), findsOne);

      await tester.tap(find.text('a. m.'));
      await tester.pumpAndSettle();
      expect(hours, <int>[18, 6]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('girar de las 11 a las 12 pasa a la tarde', (
      WidgetTester tester,
    ) async {
      final List<int> hours = await pump(tester, hour: 11, periods: _periods);
      await tester.drag(
        find.byType(AppWheelPicker).first,
        const Offset(0, -AppWheelPicker.itemExtent),
      );
      await tester.pumpAndSettle();
      expect(hours.last, 12);
      expect(
        tester
            .widget<AppSegmentedControl>(find.byType(AppSegmentedControl))
            .selectedIndex,
        1,
      );
    });
  });

  testWidgets('AppTimeFormatCard mide 152, marca la elegida y se pulsa', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await pumpOnDevice(
      tester,
      Row(
        children: <Widget>[
          for (final bool selected in <bool>[true, false])
            Expanded(
              child: AppTimeFormatCard(
                sample: selected ? '6:30' : '18:30',
                samplePeriod: selected ? _pm : null,
                label: selected ? '12 horas' : '24 horas',
                selected: selected,
                onTap: () => taps++,
              ),
            ),
        ],
      ),
    );
    expect(
      tester.getSize(find.byType(AppTimeFormatCard).first).height,
      AppTimeFormatCard.height,
    );
    expect(find.byType(AppIcon), findsOne);
    await tester.tap(find.bySemanticsLabel('12 horas, 6:30 p. m.'));
    await tester.tap(find.bySemanticsLabel('24 horas, 18:30'));
    expect(taps, 2);
  });
}
