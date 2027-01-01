import 'package:flutter/widgets.dart';

import '../tokens/app_spacing.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_segmented_control.dart';
import 'app_wheel_picker.dart';

/// Los textos de las dos mitades del día en [AppTimeWheels]: «a. m.» y
/// «p. m.».
typedef AppDayPeriodLabels = ({String am, String pm});

/// Ruedas de hora y minutos con los dos puntos en medio, de 352 de ancho.
///
/// Con [periods] la hora va de 1 a 12 y debajo sale el selector
/// `Time/Period/*`. La rueda sigue teniendo las 24 posiciones, así que al pasar
/// de las 11 a las 12 cambia también de mitad del día. Cambiarla en el selector
/// deja el número donde está.
class AppTimeWheels extends StatelessWidget {
  const AppTimeWheels({
    super.key,
    required this.hour,
    required this.minute,
    required this.hourLabel,
    required this.minuteLabel,
    required this.onHourChanged,
    required this.onMinuteChanged,
    this.periods,
    this.footer,
  });

  /// De 0 a 23, también con [periods].
  final int hour;
  final int minute;

  /// Qué se elige en cada rueda, para el lector.
  final String hourLabel;
  final String minuteLabel;

  /// Recibe siempre la hora de 0 a 23.
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;

  /// `null`, con 24 horas.
  final AppDayPeriodLabels? periods;

  /// Algo debajo de las ruedas («Eliminar»): centrado con 24 horas y, con 12, a
  /// la derecha del selector.
  final Widget? footer;

  static const double width = AppWheelPicker.width * 2 + _colonWidth;
  static const double _colonWidth = AppSpacing.s800;

  /// Entre las ruedas, el selector de [periods] y [footer].
  static const double periodGap = AppSpacing.s200;
  static const double _periodSegmentWidth = AppWheelPicker.width / 2;
  static const int _hoursPerHalfDay = Duration.hoursPerDay ~/ 2;

  static final List<String> _hours24 = <String>[
    for (int h = 0; h < Duration.hoursPerDay; h++) _two(h),
  ];
  static final List<String> _hours12 = <String>[
    for (int h = 0; h < Duration.hoursPerDay; h++)
      '${h % _hoursPerHalfDay == 0 ? _hoursPerHalfDay : h % _hoursPerHalfDay}',
  ];
  static final List<String> _minutes = <String>[
    for (int m = 0; m < Duration.minutesPerHour; m++) _two(m),
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final AppDayPeriodLabels? labels = periods;
    final Widget? below = footer;
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppWheelPicker(
                values: labels == null ? _hours24 : _hours12,
                selectedIndex: hour,
                semanticLabel: hourLabel,
                loop: true,
                onChanged: onHourChanged,
              ),
              SizedBox(
                width: _colonWidth,
                child: ExcludeSemantics(
                  child: Text(
                    ':',
                    textAlign: TextAlign.center,
                    style: AppTypography.clockMedium.copyWith(
                      color: AppThemeColors.of(context).textPrimary,
                    ),
                  ),
                ),
              ),
              AppWheelPicker(
                values: _minutes,
                selectedIndex: minute,
                semanticLabel: minuteLabel,
                loop: true,
                onChanged: onMinuteChanged,
              ),
            ],
          ),
          if (labels != null)
            Padding(
              padding: const EdgeInsets.only(top: periodGap),
              child: Row(
                spacing: periodGap,
                children: <Widget>[
                  AppSegmentedControl(
                    labels: <String>[labels.am, labels.pm],
                    selectedIndex: hour ~/ _hoursPerHalfDay,
                    segmentWidth: _periodSegmentWidth,
                    onChanged: (int half) => onHourChanged(
                      hour % _hoursPerHalfDay + half * _hoursPerHalfDay,
                    ),
                  ),
                  if (below != null)
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: below,
                      ),
                    ),
                ],
              ),
            )
          else
            ?below,
        ],
      ),
    );
  }
}
