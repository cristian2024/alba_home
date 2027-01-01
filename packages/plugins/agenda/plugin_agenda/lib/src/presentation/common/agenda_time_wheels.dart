import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import 'agenda_format.dart';

/// [AppTimeWheels] sobre un [AgendaTime], con el formato de hora elegido.
class AgendaTimeWheels extends StatelessWidget {
  const AgendaTimeWheels({
    super.key,
    required this.time,
    required this.hourLabel,
    required this.minuteLabel,
    required this.onChanged,
    this.footer,
  });

  final AgendaTime time;
  final String hourLabel;
  final String minuteLabel;
  final ValueChanged<AgendaTime> onChanged;

  /// Como en [AppTimeWheels.footer].
  final Widget? footer;

  @override
  Widget build(BuildContext context) => AppTimeWheels(
    hour: time.hour,
    minute: time.minute,
    hourLabel: hourLabel,
    minuteLabel: minuteLabel,
    periods: AgendaFormat.dayPeriods,
    onHourChanged: (int hour) => onChanged(AgendaTime(hour, time.minute)),
    onMinuteChanged: (int minute) => onChanged(AgendaTime(time.hour, minute)),
    footer: footer,
  );
}
