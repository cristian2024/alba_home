import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../domain/agenda_draft.dart';
import '../../i18n/strings.g.dart';
import '../common/agenda_choice_chip.dart';
import '../common/agenda_format.dart';
import 'agenda_picker_scaffold.dart';

/// Repetir (10.6 y 10.6b): cada cuánto y, con ciertos días, cuáles. Sin
/// ningún día elegido, no se repite.
class AgendaRepeatScreen extends StatefulWidget {
  const AgendaRepeatScreen({super.key, required this.draft});

  final AgendaDraft draft;

  @override
  State<AgendaRepeatScreen> createState() => _AgendaRepeatScreenState();
}

enum _Mode { never, daily, weekly, monthly, yearly }

class _AgendaRepeatScreenState extends State<AgendaRepeatScreen> {
  late _Mode _mode = switch (_draft.repeat) {
    NeverRepeats() => _Mode.never,
    RepeatsDaily() => _Mode.daily,
    RepeatsWeekly() => _Mode.weekly,
    RepeatsMonthly() => _Mode.monthly,
    RepeatsYearly() => _Mode.yearly,
  };

  late Set<int> _weekdays = switch (_draft.repeat) {
    RepeatsWeekly(:final Set<int> weekdays) => <int>{...weekdays},
    _ => <int>{_draft.day.weekday},
  };

  AgendaDraft get _draft => widget.draft;

  AgendaRepeat get _repeat => switch (_mode) {
    _Mode.never => const NeverRepeats(),
    _Mode.daily => const RepeatsDaily(),
    _Mode.weekly =>
      _weekdays.isEmpty ? const NeverRepeats() : RepeatsWeekly(_weekdays),
    _Mode.monthly => const RepeatsMonthly(),
    _Mode.yearly => const RepeatsYearly(),
  };

  void _toggle(int weekday, bool selected) => setState(() {
    _weekdays = <int>{
      for (final int day in _weekdays)
        if (day != weekday) day,
      if (selected) weekday,
    };
  });

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$repeat$es repeatStrings =
        agendaStrings.agenda.repeat;
    final AgendaTranslations$agenda$repeatScreen$es screenStrings =
        agendaStrings.agenda.repeatScreen;
    final bool showsDays = _mode == _Mode.weekly;
    return AgendaPickerScaffold(
      title: screenStrings.title,
      backLabel: screenStrings.back,
      onBack: () => Navigator.of(context).pop(_repeat),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s600),
        child: Column(
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s300,
              runSpacing: AppSpacing.s300,
              children: <Widget>[
                for (final (_Mode mode, String label) in <(_Mode, String)>[
                  (_Mode.never, repeatStrings.never),
                  (_Mode.daily, repeatStrings.daily),
                  (_Mode.weekly, repeatStrings.weekly),
                  (_Mode.monthly, repeatStrings.monthly),
                  (_Mode.yearly, repeatStrings.yearly),
                ])
                  AgendaChoiceChip(
                    label: label,
                    selected: mode == _mode,
                    onTap: () => setState(() => _mode = mode),
                  ),
              ],
            ),
            if (showsDays) ...<Widget>[
              const SizedBox(height: _daysGap),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.s600,
                children: <Widget>[
                  for (
                    int weekday = 1;
                    weekday <= DateTime.daysPerWeek;
                    weekday++
                  )
                    AppDayToggle(
                      label: AgendaFormat.weekdayShort(weekday),
                      semanticLabel: AgendaFormat.weekday(weekday),
                      selected: _weekdays.contains(weekday),
                      onChanged: (bool selected) => _toggle(weekday, selected),
                    ),
                ],
              ),
            ],
            const SizedBox(height: _summaryGap),
            _RepeatSummary(
              draft: _draft,
              repeat: _repeat,
              needsDays: showsDays && _weekdays.isEmpty,
            ),
          ],
        ),
      ),
    );
  }

  static const double _daysGap = 36;
  static const double _summaryGap = 44;
}

/// Qué supone lo elegido: «El día 31 de cada mes» o «Avisará los miércoles y
/// los viernes a las 20:00.».
class _RepeatSummary extends StatelessWidget {
  const _RepeatSummary({
    required this.draft,
    required this.repeat,
    required this.needsDays,
  });

  final AgendaDraft draft;
  final AgendaRepeat repeat;
  final bool needsDays;

  /// El último día que tienen todos los meses.
  static const int _shortestMonth = 28;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$repeatScreen$es screenStrings =
        agendaStrings.agenda.repeatScreen;
    final AppThemeColors theme = AppThemeColors.of(context);
    final DateTime day = draft.day;
    final bool isLeapDay =
        day.month == DateTime.february && day.day > _shortestMonth;
    final String when = AgendaFormat.repeatInSentence(repeat);
    final String at = AgendaFormat.at(draft.time);
    final String sentence = switch (draft) {
      AgendaDraft(isReminder: true) => screenStrings.reminderSummary(
        when: when,
        at: at,
      ),
      AgendaDraft(isAllDay: true) => screenStrings.allDaySummary(when: when),
      _ => screenStrings.eventSummary(when: when, at: at),
    };
    final (String? title, String text) = switch (repeat) {
      _ when needsDays => (null, screenStrings.chooseDays),
      RepeatsMonthly() => (
        screenStrings.monthlyTitle(day: day.day),
        day.day > _shortestMonth ? screenStrings.monthlyShort : sentence,
      ),
      RepeatsYearly() => (
        screenStrings.yearlyTitle(date: AgendaFormat.dayMonth(day)),
        isLeapDay ? screenStrings.leapDay : sentence,
      ),
      _ => (null, sentence),
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        spacing: AppSpacing.s300,
        children: <Widget>[
          if (title != null)
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(color: theme.textPrimary),
            ),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(color: theme.textSecondary),
          ),
        ],
      ),
    );
  }
}
