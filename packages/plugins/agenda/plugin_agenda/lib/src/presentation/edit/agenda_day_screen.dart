import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/agenda_choice_chip.dart';
import '../common/agenda_format.dart';
import 'agenda_picker_scaffold.dart';

/// Elegir día (10.5): un mes a la izquierda y los atajos a la derecha. Los días
/// pasados no se eligen.
class AgendaDayScreen extends StatefulWidget {
  const AgendaDayScreen({
    super.key,
    required this.initial,
    required this.today,
  });

  final DateTime initial;
  final DateTime today;

  @override
  State<AgendaDayScreen> createState() => _AgendaDayScreenState();
}

class _AgendaDayScreenState extends State<AgendaDayScreen> {
  late DateTime _day = widget.initial;
  late DateTime _month = _monthOf(_day.isBefore(_today) ? _today : _day);

  DateTime get _today => widget.today;

  static DateTime _monthOf(DateTime day) => DateTime.utc(day.year, day.month);

  void _choose(DateTime day) => setState(() {
    _day = day;
    _month = _monthOf(day);
  });

  void _moveMonth(int months) =>
      setState(() => _month = DateTime.utc(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$dayScreen$es dayStrings =
        agendaStrings.agenda.dayScreen;
    final bool canGoBack = _month.isAfter(_monthOf(_today));
    return AgendaPickerScaffold(
      title: dayStrings.title,
      subtitle: AgendaFormat.fullDate(_day, _today),
      backLabel: dayStrings.back,
      onBack: () => Navigator.of(context).pop(_day),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s800,
          AppSpacing.s100,
          AppSpacing.s800,
          AppSpacing.s400,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _MonthGrid(
              month: _month,
              today: _today,
              selected: _day,
              onChoose: _choose,
            ),
            const SizedBox(width: AppSpacing.s1600),
            Expanded(
              child: Column(
                children: <Widget>[
                  const SizedBox(height: AppSpacing.s100),
                  Row(
                    children: <Widget>[
                      AppIconButton(
                        icon: AppIcons.chevronLeft,
                        semanticLabel: dayStrings.previousMonth,
                        variant: AppButtonVariant.ghost,
                        onPressed: canGoBack ? () => _moveMonth(-1) : null,
                      ),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            AgendaFormat.monthYear(_month),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: AppTypography.labelLarge.copyWith(
                              color: AppThemeColors.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                      AppIconButton(
                        icon: AppIcons.chevronRight,
                        semanticLabel: dayStrings.nextMonth,
                        variant: AppButtonVariant.ghost,
                        onPressed: () => _moveMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: _shortcutsGap),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.s400,
                    runSpacing: AppSpacing.s400,
                    children: <Widget>[
                      for (final (String label, int days) in <(String, int)>[
                        (dayStrings.today, 0),
                        (dayStrings.tomorrow, 1),
                        (dayStrings.inAWeek, DateTime.daysPerWeek),
                      ])
                        AgendaChoiceChip(
                          label: label,
                          onTap: () => _choose(
                            DateTime.utc(
                              _today.year,
                              _today.month,
                              _today.day + days,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Entre el mes y los atajos.
  static const double _shortcutsGap = 36;
}

/// Un mes de lunes a domingo.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.selected,
    required this.onChoose,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onChoose;

  static const double _columnGap = AppSpacing.s200;
  static const double _labelHeight = 28;

  @override
  Widget build(BuildContext context) {
    final int daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final int blanks = month.weekday - 1;
    final int weeks = ((blanks + daysInMonth) / DateTime.daysPerWeek).ceil();
    return Column(
      children: <Widget>[
        ExcludeSemantics(
          child: Row(
            spacing: _columnGap,
            children: <Widget>[
              for (int weekday = 1; weekday <= DateTime.daysPerWeek; weekday++)
                SizedBox(
                  width: AppCalendarDay.size,
                  height: _labelHeight,
                  child: Text(
                    AgendaFormat.weekdayShort(weekday),
                    textAlign: TextAlign.center,
                    style: AppTypography.label.copyWith(
                      color: AppThemeColors.of(context).textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (int week = 0; week < weeks; week++)
          Row(
            spacing: _columnGap,
            children: <Widget>[
              for (int column = 0; column < DateTime.daysPerWeek; column++)
                _MonthCell(
                  day: DateTime.utc(
                    month.year,
                    month.month,
                    week * DateTime.daysPerWeek + column - blanks + 1,
                  ),
                  month: month,
                  today: today,
                  selected: selected,
                  onChoose: onChoose,
                ),
            ],
          ),
      ],
    );
  }
}

/// Un hueco del mes: vacío si [day] es de otro.
class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.day,
    required this.month,
    required this.today,
    required this.selected,
    required this.onChoose,
  });

  final DateTime day;
  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onChoose;

  @override
  Widget build(BuildContext context) {
    if (day.month != month.month) {
      return const SizedBox.square(dimension: AppCalendarDay.size);
    }
    return AppCalendarDay(
      day: day.day,
      semanticLabel: AgendaFormat.day(day, today),
      isToday: day == today,
      selected: day == selected,
      onTap: day.isBefore(today) ? null : () => onChoose(day),
    );
  }
}
