import 'dart:async';

import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../agenda_dependencies.dart';
import '../../domain/agenda_board.dart';
import '../../domain/agenda_service.dart';
import '../../i18n/strings.g.dart';
import '../common/agenda_board_cubit.dart';
import '../common/agenda_format.dart';
import '../common/agenda_header.dart';

/// El aviso abierto: un recordatorio (10.10), con «Posponer» (10.10b), o un
/// evento (10.11). Si hay varios, van saliendo al responder. Se cierra sola
/// cuando no queda ninguno.
///
/// Solo se cierra cuando está delante: cerrarse con otra pantalla encima (la
/// alarma) quitaría la de encima.
class AgendaAlertScreen extends StatefulWidget {
  const AgendaAlertScreen({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<AgendaAlertScreen> createState() => _AgendaAlertScreenState();
}

class _AgendaAlertScreenState extends State<AgendaAlertScreen> {
  /// Ya pidió cerrarse: no lo pide dos veces.
  bool _closing = false;

  /// El aviso para el que se elige cuánto posponer.
  String? _snoozingId;

  void _closeWhenInFront(BuildContext context) {
    final bool inFront = ModalRoute.of(context)?.isCurrent ?? true;
    if (_closing || !inFront) {
      return;
    }
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) {
        widget.onClose();
      }
    });
  }

  void _startSnoozing(AgendaService service, OpenAlert alert) {
    service.attend(alert.id);
    setState(() => _snoozingId = alert.id);
  }

  void _backToAlert(AgendaService service, OpenAlert alert) {
    service.attend(alert.id);
    setState(() => _snoozingId = null);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AgendaBoardCubit, AgendaBoard>(
        builder: (BuildContext context, AgendaBoard board) {
          final AgendaDependencies dependencies = context
              .read<AgendaBoardCubit>()
              .dependencies;
          final AgendaService service = dependencies.service;
          final List<OpenAlert> alerts = board.visibleAlerts;
          if (alerts.isEmpty) {
            _closeWhenInFront(context);
            return const Scaffold(body: SizedBox.shrink());
          }
          // Si llega otro mientras se pospone uno, sigue este.
          final OpenAlert alert = alerts.firstWhere(
            (OpenAlert open) => open.id == _snoozingId,
            orElse: () => alerts.first,
          );
          final bool isSnoozing = alert.id == _snoozingId;
          return PopScope<Object?>(
            canPop: !isSnoozing,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (!didPop) {
                _backToAlert(service, alert);
              }
            },
            child: Scaffold(
              body: SafeArea(
                child: isSnoozing
                    ? _SnoozeView(
                        alert: alert,
                        dependencies: dependencies,
                        onBack: () => _backToAlert(service, alert),
                      )
                    : _AlertView(
                        alert: alert,
                        dependencies: dependencies,
                        onSnooze: () => _startSnoozing(service, alert),
                      ),
              ),
            ),
          );
        },
      );
}

class _AlertView extends StatelessWidget {
  const _AlertView({
    required this.alert,
    required this.dependencies,
    required this.onSnooze,
  });

  final OpenAlert alert;
  final AgendaDependencies dependencies;
  final VoidCallback onSnooze;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$alertView$es alertStrings =
        agendaStrings.agenda.alertView;
    final AgendaService service = dependencies.service;
    final AgendaItem item = alert.item;
    final bool isReminder = item.isReminder;
    final DateTime now = dependencies.clock.nowUtc();
    final bool canRemindAtStart = alert.occurrence.startAlertAt.isAfter(now);
    return AppFullScreenAlert(
      icon: isReminder
          ? (alert.isSilent ? AppIcons.bell : AppIcons.bellRing)
          : AppIcons.calendar,
      title: item.name,
      subtitle: AgendaFormat.alertMessage(
        alert.occurrence,
        now: now,
        wallClock: dependencies.wallClock,
        isSilent: alert.isSilent,
      ),
      variant: AppToneScope.of(context) == AppTone.night
          ? AppFullScreenVariant.night
          : AppFullScreenVariant.normal,
      secondary: isReminder
          ? AppAlertAction(
              label: alertStrings.snooze,
              icon: AppIcons.timer,
              onPressed: onSnooze,
            )
          : canRemindAtStart
          ? AppAlertAction(
              label: alertStrings.remindAtStart,
              icon: AppIcons.bell,
              onPressed: () => unawaited(service.remindAtStart(alert)),
            )
          : null,
      primary: AppAlertAction(
        label: isReminder ? alertStrings.done : alertStrings.ok,
        icon: AppIcons.check,
        onPressed: () => unawaited(service.respond(alert)),
      ),
    );
  }
}

/// 10.10b: cuánto posponer, con la hora a la que volverá a avisar.
class _SnoozeView extends StatelessWidget {
  const _SnoozeView({
    required this.alert,
    required this.dependencies,
    required this.onBack,
  });

  final OpenAlert alert;
  final AgendaDependencies dependencies;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$snooze$es snoozeStrings =
        agendaStrings.agenda.snooze;
    final bool isNight = AppToneScope.of(context) == AppTone.night;
    final DateTime now = dependencies.clock.nowUtc();
    final AgendaItem item = alert.item;
    void snooze(AgendaSnooze choice) => unawaited(
      dependencies.service.snooze(item.id, alert.occurrence.day, choice),
    );
    return Column(
      children: <Widget>[
        AgendaHeader(
          title: snoozeStrings.title,
          subtitle: item.name,
          leading: AppIcons.chevronLeft,
          leadingLabel: snoozeStrings.back,
          onLeading: onBack,
          isNight: isNight,
          top: AppSpacing.s100,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s800,
              _questionGap,
              AppSpacing.s800,
              AppSpacing.s800,
            ),
            child: Column(
              children: <Widget>[
                Text(
                  snoozeStrings.question,
                  textAlign: TextAlign.center,
                  style: AppTypography.display.copyWith(
                    color: isNight
                        ? AppNightColors.textPrimary
                        : AppThemeColors.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s1200),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.s400,
                  runSpacing: AppSpacing.s400,
                  children: <Widget>[
                    for (final (AgendaSnooze choice, String label)
                        in <(AgendaSnooze, String)>[
                          (AgendaSnooze.tenMinutes, snoozeStrings.tenMinutes),
                          (AgendaSnooze.oneHour, snoozeStrings.oneHour),
                          (AgendaSnooze.tomorrow, snoozeStrings.tomorrow),
                        ])
                      isNight
                          ? AppButton(
                              label: label,
                              variant: AppButtonVariant.night,
                              onPressed: () => snooze(choice),
                            )
                          : AppSavedChip(
                              label: label,
                              duration: AgendaFormat.short(
                                AgendaFormat.localTime(
                                  choice.until(
                                    item,
                                    now,
                                    dependencies.wallClock,
                                  ),
                                  dependencies.wallClock,
                                ),
                              ),
                              onTap: () => snooze(choice),
                            ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Entre la cabecera y la pregunta.
  static const double _questionGap = 44;
}
