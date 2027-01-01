import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:clock_contract/clock_contract.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/agenda_draft.dart';
import '../../i18n/strings.g.dart';
import '../common/agenda_format.dart';
import '../common/agenda_header.dart';
import '../common/agenda_time_wheels.dart';
import 'agenda_alert_choice_screen.dart';
import 'agenda_day_screen.dart';
import 'agenda_edit_cubit.dart';
import 'agenda_forecast_text.dart';
import 'agenda_hours_screen.dart';
import 'agenda_name_screen.dart';
import 'agenda_question_screen.dart';
import 'agenda_repeat_screen.dart';

/// Crear o editar un recordatorio (10.3 y 10.3d) o un evento (10.3b). Salir con
/// cambios pregunta antes; en una serie, guardar y borrar preguntan si solo
/// esta vez o todas (10.9 y 10.9b).
class AgendaEditScreen extends StatefulWidget {
  const AgendaEditScreen({
    super.key,
    required this.wallClock,
    required this.onDone,
  });

  final WallClock wallClock;

  /// Al guardar, borrar o descartar.
  final VoidCallback onDone;

  @override
  State<AgendaEditScreen> createState() => _AgendaEditScreenState();
}

class _AgendaEditScreenState extends State<AgendaEditScreen> {
  /// Ya está guardando o borrando: un segundo toque no lo repite.
  bool _finishing = false;

  AgendaEditCubit get _cubit => context.read<AgendaEditCubit>();

  @override
  void initState() {
    super.initState();
    if (_cubit.state.isMissing) {
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        if (mounted) {
          widget.onDone();
        }
      });
    }
  }

  Future<T?> _open<T>(Widget screen) => Navigator.of(
    context,
  ).push<T>(MaterialPageRoute<T>(builder: (BuildContext context) => screen));

  Future<void> _finish(Future<void> Function() action) async {
    if (_finishing) {
      return;
    }
    _finishing = true;
    await action();
    if (mounted) {
      widget.onDone();
    }
  }

  Future<void> _close() async {
    final AgendaEditState state = _cubit.state;
    if (state.isDirty &&
        !await AgendaQuestions.confirmDiscard(
          context,
          name: state.entry?.item.name,
        )) {
      return;
    }
    if (mounted) {
      widget.onDone();
    }
  }

  Future<void> _save() async {
    if (_cubit.state.draft.name.trim().isEmpty && !await _editName()) {
      return;
    }
    final AgendaEditState state = _cubit.state;
    if (!state.isNew && !state.isDirty) {
      widget.onDone();
      return;
    }
    // Mientras se escribía el nombre pudo pasar la hora.
    if (!state.canSave) {
      return;
    }
    SeriesScope? scope = SeriesScope.all;
    if (_cubit.asksOnSave && mounted) {
      scope = await AgendaQuestions.askScope(
        context,
        item: state.entry!.item,
        day: state.day!,
        isDeleting: false,
      );
    }
    if (scope != null && mounted) {
      await _finish(() => _cubit.save(onlyDay: scope == SeriesScope.onlyDay));
    }
  }

  Future<void> _delete() async {
    final AgendaEditState state = _cubit.state;
    final AgendaItem item = state.entry!.item;
    SeriesScope? scope = SeriesScope.all;
    if (item.isRepeating) {
      scope = await AgendaQuestions.askScope(
        context,
        item: item,
        day: state.day!,
        isDeleting: true,
      );
    }
    if (scope != null && mounted) {
      await _finish(() => _cubit.delete(onlyDay: scope == SeriesScope.onlyDay));
    }
  }

  /// `false` si se queda sin nombre.
  Future<bool> _editName() async {
    final AgendaDraft draft = _cubit.state.draft;
    final String? name = await _open<String>(
      Builder(
        builder: (BuildContext context) => AgendaNameScreen(
          kind: draft.kind,
          initialName: draft.name,
          onDone: (String? name) => Navigator.of(context).pop(name),
        ),
      ),
    );
    if (name == null || !mounted) {
      return false;
    }
    _cubit.setName(name);
    return name.isNotEmpty;
  }

  Future<void> _editDay() async {
    final AgendaEditState state = _cubit.state;
    final DateTime? day = await _open<DateTime>(
      AgendaDayScreen(initial: state.draft.day, today: state.today),
    );
    if (day != null && mounted) {
      _cubit.setDay(day);
    }
  }

  Future<void> _editRepeat() async {
    final AgendaRepeat? repeat = await _open<AgendaRepeat>(
      AgendaRepeatScreen(draft: _cubit.state.draft),
    );
    if (repeat != null && mounted && repeat != _cubit.state.draft.repeat) {
      _cubit.setRepeat(repeat);
    }
  }

  Future<void> _editHours() async {
    final (AgendaTime, AgendaTime)? hours =
        await _open<(AgendaTime, AgendaTime)>(
          AgendaHoursScreen(draft: _cubit.state.draft),
        );
    if (hours != null && mounted) {
      _cubit.setHours(hours.$1, hours.$2);
    }
  }

  Future<void> _editAlert() async {
    final AgendaEditCubit cubit = _cubit;
    final AgendaDraft draft = cubit.state.draft;
    final AgendaAlert? alert = await _open<AgendaAlert>(
      AgendaAlertChoiceScreen(
        initial: draft.alert,
        isAllDay: draft.isAllDay,
        sentenceFor: (AgendaAlert alert) =>
            _forecastText(cubit.state, cubit.forecastWith(alert)),
      ),
    );
    if (alert != null && mounted) {
      cubit.setAlert(alert);
    }
  }

  String _forecastText(
    AgendaEditState state,
    AgendaForecast forecast, {
    bool short = false,
  }) => AgendaForecastText.of(
    forecast,
    minute: state.minute,
    today: state.today,
    wallClock: widget.wallClock,
    short: short,
  );

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$edit$es editStrings =
        agendaStrings.agenda.edit;
    return BlocBuilder<AgendaEditCubit, AgendaEditState>(
      builder: (BuildContext context, AgendaEditState state) {
        if (state.isMissing) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final AgendaDraft draft = state.draft;
        final bool isReminder = draft.isReminder;
        final bool isNew = state.isNew;
        final Widget? nightField = state.alertsAtNight
            ? _NightField(state: state)
            : null;
        // Con 12 horas, al lado del selector «a. m. / p. m.» de las ruedas.
        final bool isBesidePeriod =
            isReminder && AgendaFormat.dayPeriods != null;
        final Widget? footer = !isNew
            ? _DeleteButton(
                label: isReminder
                    ? editStrings.deleteReminder
                    : editStrings.deleteEvent,
                shortLabel: isBesidePeriod ? editStrings.delete : null,
                onPressed: () => unawaited(_delete()),
              )
            : isReminder || nightField == null
            ? _Note(
                // En el hueco estrecho, una línea por cada parte: «Avisará
                // hoy,» y «en 6 h 26 min».
                isBesidePeriod
                    ? _forecastText(
                        state,
                        state.forecast,
                      ).replaceFirst(', ', ',\n')
                    : _forecastText(state, state.forecast),
                top: isBesidePeriod
                    ? 0
                    : isReminder
                    ? AppSpacing.s600
                    : AppSpacing.s800,
              )
            : null;
        return PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) {
              unawaited(_close());
            }
          },
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: <Widget>[
                  AgendaHeader(
                    title: isNew
                        ? editStrings.titleNew
                        : isReminder
                        ? editStrings.titleReminder
                        : editStrings.titleEvent,
                    subtitle: isNew
                        ? ''
                        : _forecastText(state, state.forecast, short: true),
                    leading: AppIcons.x,
                    leadingLabel: editStrings.close,
                    onLeading: () => unawaited(_close()),
                    center: isNew
                        ? AppSegmentedControl(
                            labels: <String>[
                              editStrings.reminder,
                              editStrings.event,
                            ],
                            selectedIndex: isReminder ? 0 : 1,
                            onChanged: (int index) => _cubit.setKind(
                              index == 0
                                  ? AgendaKind.reminder
                                  : AgendaKind.event,
                            ),
                          )
                        : null,
                    action: AppButton(
                      label: editStrings.save,
                      icon: AppIcons.check,
                      size: AppButtonSize.standard,
                      onPressed: state.canSave
                          ? () => unawaited(_save())
                          : null,
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s800,
                        AppSpacing.s400,
                        AppSpacing.s800,
                        _bottomGap,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            width: _leftWidth,
                            child: Column(
                              children: <Widget>[
                                if (isReminder)
                                  AgendaTimeWheels(
                                    time: draft.time,
                                    hourLabel: editStrings.hours,
                                    minuteLabel: editStrings.minutes,
                                    onChanged: _cubit.setTime,
                                    footer: footer,
                                  )
                                else ...<Widget>[
                                  _EventFields(
                                    draft: draft,
                                    onEditHours: () => unawaited(_editHours()),
                                    onAllDayChanged: _cubit.setAllDay,
                                    nightField: nightField,
                                  ),
                                  ?footer,
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s400),
                          Expanded(
                            child: Column(
                              spacing: AppSpacing.s200,
                              children: <Widget>[
                                AppSettingsField(
                                  label: editStrings.name,
                                  value: draft.name.isEmpty
                                      ? editStrings.noName
                                      : draft.name,
                                  onTap: () => unawaited(_editName()),
                                ),
                                AppSettingsField(
                                  label: editStrings.day,
                                  value: AgendaFormat.day(
                                    draft.day,
                                    state.today,
                                  ),
                                  onTap: () => unawaited(_editDay()),
                                ),
                                AppSettingsField(
                                  label: editStrings.repeat,
                                  value: AgendaFormat.repeat(draft.repeat),
                                  onTap: () => unawaited(_editRepeat()),
                                ),
                                if (!isReminder)
                                  AppSettingsField(
                                    label: editStrings.alert,
                                    value: AgendaFormat.alert(
                                      draft.alert,
                                      isAllDay: draft.isAllDay,
                                    ),
                                    onTap: () => unawaited(_editAlert()),
                                  )
                                else
                                  ?nightField,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static const double _leftWidth = 368;

  /// Lo que queda debajo del cuarto campo.
  static const double _bottomGap = 11;
}

/// Las horas de un evento (10.3b). [nightField] no está en Penpot para los
/// eventos: va aquí porque la otra columna ya tiene cuatro campos.
class _EventFields extends StatelessWidget {
  const _EventFields({
    required this.draft,
    required this.onEditHours,
    required this.onAllDayChanged,
    required this.nightField,
  });

  final AgendaDraft draft;
  final VoidCallback onEditHours;
  final ValueChanged<bool> onAllDayChanged;
  final Widget? nightField;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$edit$es editStrings =
        agendaStrings.agenda.edit;
    final TimeText start = AgendaFormat.digits(draft.time);
    final TimeText end = AgendaFormat.digits(draft.endTime);
    return Column(
      spacing: AppSpacing.s200,
      children: <Widget>[
        if (!draft.isAllDay) ...<Widget>[
          AppTimeField(
            label: editStrings.starts,
            time: start.digits,
            period: start.period,
            onTap: onEditHours,
          ),
          AppTimeField(
            label: editStrings.ends,
            time: end.digits,
            period: end.period,
            onTap: onEditHours,
          ),
        ],
        AppSwitchField(
          label: editStrings.allDay,
          value: draft.isAllDay,
          onChanged: onAllDayChanged,
        ),
        ?nightField,
      ],
    );
  }
}

/// «Sonar también de noche» (10.3c), con el horario de noche.
class _NightField extends StatelessWidget {
  const _NightField({required this.state});

  final AgendaEditState state;

  static String _time(int minutes) =>
      AgendaFormat.short(AgendaTime.fromMinutes(minutes));

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$edit$es editStrings =
        agendaStrings.agenda.edit;
    final NightHours hours = state.nightHours!;
    return AppSwitchField(
      label: editStrings.night,
      detail: editStrings.nightDetail(
        start: _time(hours.start),
        end: _time(hours.end),
      ),
      value: state.draft.soundsAtNight,
      onChanged: context.read<AgendaEditCubit>().setSoundsAtNight,
    );
  }
}

/// Cuándo avisará, debajo de la hora.
class _Note extends StatelessWidget {
  const _Note(this.text, {required this.top});

  final String text;

  /// Separación de lo de arriba.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.body.copyWith(
          color: AppThemeColors.of(context).textSecondary,
        ),
      ),
    ),
  );
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton({
    required this.label,
    required this.onPressed,
    this.shortLabel,
  });

  /// «Borrar recordatorio»: lo que lee el lector.
  final String label;

  /// «Borrar», cuando va al lado del selector «a. m. / p. m.» y a su altura.
  final String? shortLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color dangerColor = theme.textDanger;
    return Padding(
      padding: EdgeInsets.only(top: shortLabel == null ? AppSpacing.s400 : 0),
      child: AppPressable(
        onTap: onPressed,
        pressedColor: theme.bgDangerSubtle,
        borderRadius: BorderRadius.circular(AppRadii.full),
        semanticLabel: label,
        child: SizedBox(
          height: AppSizes.controlMedium,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s600),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.s200,
              children: <Widget>[
                AppIcon(
                  AppIcons.trash,
                  size: AppSizes.iconSmall,
                  color: dangerColor,
                ),
                Text(
                  shortLabel ?? label,
                  style: AppTypography.label.copyWith(color: dangerColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
