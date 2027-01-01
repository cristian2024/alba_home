import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../i18n/strings.g.dart';
import '../common/clock_format.dart';
import 'night_schedule_cubit.dart';

/// Horario de noche (08.2): cuándo empieza y cuándo termina, con ruedas. Se
/// guarda al girar.
class NightScheduleScreen extends StatelessWidget {
  const NightScheduleScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ClockTranslations$clock$nightSchedule$es scheduleStrings =
        clockStrings.clock.nightSchedule;
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle labelStyle = AppTypography.label.copyWith(
      color: theme.textSecondary,
    );
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<NightScheduleCubit, NightScheduleState>(
          builder: (BuildContext context, NightScheduleState state) {
            final NightScheduleCubit cubit = context.read<NightScheduleCubit>();
            // Con 12 horas, el selector ocupa el sitio de la nota.
            final bool isNoteOnTop = ClockFormat.dayPeriods != null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: AppSizes.controlLarge,
                  child: Row(
                    children: <Widget>[
                      const SizedBox(width: AppSpacing.s200),
                      AppIconButton(
                        icon: AppIcons.chevronLeft,
                        semanticLabel: scheduleStrings.back,
                        variant: AppButtonVariant.ghost,
                        onPressed: onBack,
                      ),
                      const SizedBox(width: AppSpacing.s200),
                      Semantics(
                        header: true,
                        child: Text(
                          scheduleStrings.title,
                          style: AppTypography.title.copyWith(
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      if (isNoteOnTop) ...<Widget>[
                        const SizedBox(width: AppSpacing.s400),
                        Expanded(
                          child: _Note(
                            sameTime: state.sameTime,
                            text: scheduleStrings.shortNote,
                            style: AppTypography.bodyLarge,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s800),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: <Widget>[
                        Padding(
                          // Como en Penpot: «Termina» acaba a 72 del borde
                          // derecho.
                          padding: const EdgeInsets.only(
                            left: AppSpacing.s1000,
                            right: AppSpacing.s1600 + AppSpacing.s200,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              _TimeWheels(
                                label: scheduleStrings.starts,
                                labelStyle: labelStyle,
                                hour: state.start.hour,
                                minute: state.start.minute,
                                hoursLabel: scheduleStrings.startHours,
                                minutesLabel: scheduleStrings.startMinutes,
                                onHour: cubit.setStartHour,
                                onMinute: cubit.setStartMinute,
                              ),
                              _TimeWheels(
                                label: scheduleStrings.ends,
                                labelStyle: labelStyle,
                                hour: state.end.hour,
                                minute: state.end.minute,
                                hoursLabel: scheduleStrings.endHours,
                                minutesLabel: scheduleStrings.endMinutes,
                                onHour: cubit.setEndHour,
                                onMinute: cubit.setEndMinute,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s800,
                            AppSpacing.s400,
                            AppSpacing.s800,
                            AppSpacing.s500,
                          ),
                          child: isNoteOnTop
                              ? null
                              : _Note(
                                  sameTime: state.sameTime,
                                  text: scheduleStrings.note,
                                  style: AppTypography.body,
                                  textAlign: TextAlign.center,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Cómo cambia la pantalla o, en rojo, que las dos horas son la misma.
class _Note extends StatelessWidget {
  const _Note({
    required this.sameTime,
    required this.text,
    required this.style,
    this.textAlign,
  });

  final bool sameTime;
  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        sameTime ? clockStrings.clock.nightSchedule.sameTime : text,
        textAlign: textAlign,
        style: style.copyWith(
          color: sameTime ? theme.textDanger : theme.textSecondary,
        ),
      ),
    );
  }
}

/// «Empieza» o «Termina» con sus ruedas de horas y minutos.
class _TimeWheels extends StatelessWidget {
  const _TimeWheels({
    required this.label,
    required this.labelStyle,
    required this.hour,
    required this.minute,
    required this.hoursLabel,
    required this.minutesLabel,
    required this.onHour,
    required this.onMinute,
  });

  final String label;
  final TextStyle labelStyle;
  final int hour;
  final int minute;
  final String hoursLabel;
  final String minutesLabel;
  final ValueChanged<int> onHour;
  final ValueChanged<int> onMinute;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Text(label, style: labelStyle),
      AppTimeWheels(
        hour: hour,
        minute: minute,
        hourLabel: hoursLabel,
        minuteLabel: minutesLabel,
        periods: ClockFormat.dayPeriods,
        onHourChanged: onHour,
        onMinuteChanged: onMinute,
      ),
    ],
  );
}
