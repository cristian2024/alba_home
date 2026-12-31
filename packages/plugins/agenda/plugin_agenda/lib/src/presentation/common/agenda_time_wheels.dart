import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Ruedas de hora y minutos con los dos puntos en medio, de 352 de ancho.
class AgendaTimeWheels extends StatelessWidget {
  const AgendaTimeWheels({
    super.key,
    required this.time,
    required this.hourLabel,
    required this.minuteLabel,
    required this.onChanged,
  });

  final AgendaTime time;
  final String hourLabel;
  final String minuteLabel;
  final ValueChanged<AgendaTime> onChanged;

  static const double width = AppWheelPicker.width * 2 + _colonWidth;
  static const double _colonWidth = 32;

  static final List<String> _hours = <String>[
    for (int h = 0; h < Duration.hoursPerDay; h++) h.toString().padLeft(2, '0'),
  ];
  static final List<String> _minutes = <String>[
    for (int m = 0; m < Duration.minutesPerHour; m++)
      m.toString().padLeft(2, '0'),
  ];

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      AppWheelPicker(
        values: _hours,
        selectedIndex: time.hour,
        semanticLabel: hourLabel,
        loop: true,
        onChanged: (int hour) => onChanged(AgendaTime(hour, time.minute)),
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
        selectedIndex: time.minute,
        semanticLabel: minuteLabel,
        loop: true,
        onChanged: (int minute) => onChanged(AgendaTime(time.hour, minute)),
      ),
    ],
  );
}
