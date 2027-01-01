import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:time_format/time_format.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/agenda_board.dart';
import '../../domain/agenda_service.dart';
import '../../i18n/strings.g.dart';
import '../common/agenda_board_cubit.dart';
import '../common/agenda_format.dart';
import '../common/agenda_header.dart';
import '../common/agenda_layout.dart';

/// La agenda (10.1): lo que quedó sin hacer y lo que viene, por días. Lo
/// recién hecho o borrado sigue unos segundos con «Deshacer» (10.1b). Vacía,
/// 10.2.
class AgendaListScreen extends StatelessWidget {
  const AgendaListScreen({
    super.key,
    required this.onCreate,
    required this.onOpen,
  });

  final VoidCallback onCreate;

  /// Editar la vez de un día.
  final void Function(String itemId, DateTime day) onOpen;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$es strings = agendaStrings.agenda;
    final AgendaTranslations$agenda$empty$es emptyStrings = strings.empty;
    return BlocBuilder<AgendaBoardCubit, AgendaBoard>(
      builder: (BuildContext context, AgendaBoard board) {
        final bool isEmpty = board.list.isEmpty && board.recent.isEmpty;
        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: <Widget>[
                if (isEmpty)
                  Positioned.fill(
                    top: AgendaLayout.emptyTop,
                    child: SingleChildScrollView(
                      child: Center(
                        child: AppEmptyState(
                          icon: AppIcons.calendar,
                          title: emptyStrings.title,
                          message: emptyStrings.body,
                          actionSize: AppButtonSize.large,
                          action: AppAlertAction(
                            label: strings.create,
                            icon: AppIcons.plus,
                            onPressed: onCreate,
                          ),
                        ),
                      ),
                    ),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AgendaHeader(
                      title: strings.title,
                      subtitle: isEmpty ? '' : AgendaFormat.summary(board),
                      top: AppSpacing.s100,
                      action: isEmpty
                          ? null
                          : AppButton(
                              label: strings.create,
                              icon: AppIcons.plus,
                              onPressed: onCreate,
                            ),
                    ),
                    if (!isEmpty)
                      Expanded(
                        child: _Sections(board: board, onOpen: onOpen),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Una fila: algo que viene o quedó pendiente, o algo recién hecho o borrado.
class _RowData {
  const _RowData(this.occurrence, [this.change]);

  final AgendaOccurrence occurrence;
  final RecentChange? change;
}

class _Sections extends StatelessWidget {
  const _Sections({required this.board, required this.onOpen});

  final AgendaBoard board;
  final void Function(String itemId, DateTime day) onOpen;

  static List<_RowData> _sorted(List<_RowData> rows) => rows
    ..sort((_RowData a, _RowData b) {
      final int byStart = a.occurrence.startsAt.compareTo(
        b.occurrence.startsAt,
      );
      return byStart != 0
          ? byStart
          : a.occurrence.item.name.compareTo(b.occurrence.item.name);
    });

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$list$es listStrings =
        agendaStrings.agenda.list;
    final DateTime today = board.today;
    final List<_RowData> pending = <_RowData>[
      for (final AgendaOccurrence occurrence in board.list.pending)
        _RowData(occurrence),
    ];
    final Map<DateTime, List<_RowData>> days = <DateTime, List<_RowData>>{
      for (final AgendaDay day in board.list.days)
        day.day: <_RowData>[
          for (final AgendaOccurrence occurrence in day.occurrences)
            _RowData(occurrence),
        ],
    };
    for (final RecentChange change in board.recent) {
      final AgendaOccurrence occurrence = change.occurrence;
      final DateTime day = occurrence.day.isBefore(today)
          ? today
          : occurrence.day;
      (change.wasPending ? pending : days.putIfAbsent(day, () => <_RowData>[]))
          .add(_RowData(occurrence, change));
    }
    final List<DateTime> order = days.keys.toList()..sort();
    final List<(String, List<_RowData>)> sections = <(String, List<_RowData>)>[
      if (pending.isNotEmpty) (listStrings.pendingHeader, _sorted(pending)),
      for (final DateTime day in order)
        (AgendaFormat.day(day, today), _sorted(days[day]!)),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s800,
        _topGap,
        AppSpacing.s800,
        AppSpacing.s800,
      ),
      children: <Widget>[
        for (int index = 0; index < sections.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: AppSpacing.s300),
          _SectionTitle(sections[index].$1),
          const SizedBox(height: AppSpacing.s100),
          for (int row = 0; row < sections[index].$2.length; row++) ...<Widget>[
            if (row > 0) const SizedBox(height: AppSpacing.s200),
            _AgendaListRow(
              key: ValueKey<String>(
                '${sections[index].$2[row].occurrence.item.id}'
                '@${sections[index].$2[row].occurrence.day}',
              ),
              board: board,
              data: sections[index].$2[row],
              onOpen: onOpen,
            ),
          ],
        ],
      ],
    );
  }

  /// Entre la cabecera y el primer día.
  static const double _topGap = AppSpacing.s150;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  static const double _height = 20;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.label.copyWith(
          color: AppThemeColors.of(context).textSecondary,
        ),
      ),
    ),
  );
}

class _AgendaListRow extends StatelessWidget {
  const _AgendaListRow({
    super.key,
    required this.board,
    required this.data,
    required this.onOpen,
  });

  final AgendaBoard board;
  final _RowData data;
  final void Function(String itemId, DateTime day) onOpen;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$list$es listStrings =
        agendaStrings.agenda.list;
    final AgendaBoardCubit cubit = context.read<AgendaBoardCubit>();
    final AgendaService service = cubit.dependencies.service;
    final WallClock wallClock = cubit.dependencies.wallClock;
    final AgendaOccurrence occurrence = data.occurrence;
    final AgendaItem item = occurrence.item;
    final AgendaTime? time = item.time;
    final TimeText timeText = time == null
        ? TimeText(listStrings.allDay)
        : AgendaFormat.digits(time);
    final RecentChange? change = data.change;
    if (change != null) {
      final bool isDone = change.kind == RecentKind.done;
      return AppAgendaRow(
        variant: AppAgendaRowVariant.done,
        time: timeText.digits,
        period: timeText.period,
        isAllDay: item.isAllDay,
        icon: isDone ? AppIcons.check : AppIcons.trash,
        name: item.name,
        detail: isDone ? listStrings.done : listStrings.deleted,
        onTap: null,
        action: AppAlertAction(
          label: listStrings.undo,
          icon: AppIcons.repeat,
          semanticLabel: listStrings.undoSemantic(name: item.name),
          onPressed: () => unawaited(service.undo(change)),
        ),
      );
    }
    final bool isPending = board.list.pending.contains(occurrence);
    final DateTime? snoozedUntil = isPending
        ? board.snoozedUntil(occurrence)
        : null;
    final bool canBeDone =
        item.isReminder && !occurrence.day.isAfter(board.today);
    return AppAgendaRow(
      variant: isPending && snoozedUntil == null
          ? AppAgendaRowVariant.pending
          : AppAgendaRowVariant.normal,
      time: timeText.digits,
      period: timeText.period,
      isAllDay: item.isAllDay,
      icon: item.isReminder ? AppIcons.bell : AppIcons.calendar,
      name: item.name,
      detail: switch (snoozedUntil) {
        final DateTime until => listStrings.snoozedUntil(
          when: AgendaFormat.momentInSentence(until, board.today, wallClock),
        ),
        null when isPending => listStrings.pendingSince(
          day: AgendaFormat.dayInSentence(occurrence.day, board.today),
        ),
        null => AgendaFormat.rowDetail(item),
      },
      onTap: () => onOpen(item.id, occurrence.day),
      action: canBeDone
          ? AppAlertAction(
              label: listStrings.done,
              icon: AppIcons.check,
              semanticLabel: listStrings.doneSemantic(name: item.name),
              onPressed: () => unawaited(service.done(item.id, occurrence.day)),
            )
          : null,
    );
  }
}
