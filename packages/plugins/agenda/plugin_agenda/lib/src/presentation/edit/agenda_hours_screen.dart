import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../domain/agenda_draft.dart';
import '../../i18n/strings.g.dart';
import '../common/agenda_format.dart';
import '../common/agenda_time_wheels.dart';
import 'agenda_picker_scaffold.dart';

/// Horas del evento (10.7). Mover la de empezar mueve la de terminar: dura lo
/// mismo.
class AgendaHoursScreen extends StatefulWidget {
  const AgendaHoursScreen({super.key, required this.draft});

  final AgendaDraft draft;

  @override
  State<AgendaHoursScreen> createState() => _AgendaHoursScreenState();
}

class _AgendaHoursScreenState extends State<AgendaHoursScreen> {
  late AgendaDraft _draft = widget.draft;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$hoursScreen$es hoursStrings =
        agendaStrings.agenda.hoursScreen;
    final AgendaTranslations$agenda$edit$es editStrings =
        agendaStrings.agenda.edit;
    final Duration length = _draft.length;
    return AgendaPickerScaffold(
      title: hoursStrings.title,
      subtitle: length == Duration.zero
          ? ''
          : hoursStrings.lasts(duration: AgendaFormat.duration(length)),
      backLabel: hoursStrings.back,
      onBack: () => Navigator.of(context).pop((_draft.time, _draft.endTime)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s1000,
          AppSpacing.s300,
          AppSpacing.s1000,
          AppSpacing.s400,
        ),
        child: Column(
          spacing: AppSpacing.s400,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                _LabeledWheels(
                  label: editStrings.starts,
                  hourLabel: hoursStrings.startHour,
                  minuteLabel: hoursStrings.startMinute,
                  time: _draft.time,
                  onChanged: (AgendaTime time) =>
                      setState(() => _draft = _draft.startingAt(time)),
                ),
                _LabeledWheels(
                  label: editStrings.ends,
                  hourLabel: hoursStrings.endHour,
                  minuteLabel: hoursStrings.endMinute,
                  time: _draft.endTime,
                  onChanged: (AgendaTime time) =>
                      setState(() => _draft = _draft.copyWith(endTime: time)),
                ),
              ],
            ),
            Text(
              hoursStrings.hint,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppThemeColors.of(context).textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledWheels extends StatelessWidget {
  const _LabeledWheels({
    required this.label,
    required this.hourLabel,
    required this.minuteLabel,
    required this.time,
    required this.onChanged,
  });

  final String label;
  final String hourLabel;
  final String minuteLabel;
  final AgendaTime time;
  final ValueChanged<AgendaTime> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.s100,
    children: <Widget>[
      Text(
        label,
        style: AppTypography.label.copyWith(
          color: AppThemeColors.of(context).textSecondary,
        ),
      ),
      AgendaTimeWheels(
        time: time,
        hourLabel: hourLabel,
        minuteLabel: minuteLabel,
        onChanged: onChanged,
      ),
    ],
  );
}
