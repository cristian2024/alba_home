import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../i18n/strings.g.dart';
import '../kitchen/kitchen_cubit.dart';
import 'kitchen_format.dart';

/// Tarjeta de un temporizador (`Timer/Card/*`) conectada a la cocina: en
/// marcha, en pausa, terminado (05.6) o detenido con «Deshacer».
class KitchenTimerCard extends StatelessWidget {
  const KitchenTimerCard({super.key, required this.timer, required this.state});

  final KitchenTimer timer;
  final KitchenViewState state;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$card$es cardStrings =
        kitchenStrings.kitchen.card;
    final KitchenCubit cubit = context.read<KitchenCubit>();
    final String name = KitchenFormat.name(timer.name);
    final StoppedTimer? stopped = state.stoppedOf(timer.id);
    final DateTime now = stopped?.stoppedAt ?? state.now;
    final Duration remaining = timer.remaining(now);
    final AppTimerStatus status = stopped != null
        ? AppTimerStatus.stopped
        : switch (timer.status(now)) {
            KitchenTimerStatus.running => AppTimerStatus.running,
            KitchenTimerStatus.paused => AppTimerStatus.paused,
            KitchenTimerStatus.finished => AppTimerStatus.finished,
          };
    return AppTimerCard(
      name: name,
      statusLabel: switch (status) {
        AppTimerStatus.running => KitchenFormat.left(remaining),
        AppTimerStatus.paused => kitchenStrings.kitchen.paused,
        AppTimerStatus.finished => KitchenFormat.ready(timer.name),
        AppTimerStatus.stopped => KitchenFormat.stopped(timer.name),
      },
      remaining: KitchenFormat.countdown(remaining),
      remainingSemantic: KitchenFormat.spoken(remaining),
      progress: timer.progress(now),
      status: status,
      labels: AppTimerCardLabels(
        addMinute: cardStrings.addMinute,
        addMinuteSemantic: cardStrings.addMinuteSemantic(name: name),
        pauseSemantic: cardStrings.pause(name: name),
        resumeSemantic: cardStrings.resume(name: name),
        dismissSemantic: cardStrings.dismiss(name: name),
        stopSemantic: cardStrings.stop(name: name),
        undo: cardStrings.undo,
        undoSemantic: cardStrings.undoSemantic(name: name),
      ),
      onAddMinute: () => cubit.addMinute(timer.id),
      onToggle: switch (status) {
        AppTimerStatus.running => () => cubit.pause(timer.id),
        AppTimerStatus.paused => () => cubit.resume(timer.id),
        AppTimerStatus.finished => () => cubit.dismiss(timer.id),
        AppTimerStatus.stopped => null,
      },
      onStop: () => cubit.stop(timer.id),
      onUndo: () => cubit.undo(timer.id),
      undoCountdown: stopped == null
          ? null
          : cardStrings.undoCountdown(seconds: cubit.undoSecondsLeft(stopped)),
    );
  }
}

/// Barra de progreso de 8 de la vista de un temporizador (05.2b), como la de
/// la tarjeta: ámbar en marcha, gris en pausa.
class KitchenProgressTrack extends StatelessWidget {
  const KitchenProgressTrack({
    super.key,
    required this.progress,
    required this.active,
    required this.width,
  });

  final double progress;
  final bool active;
  final double width;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: Container(
        width: width,
        height: AppSpacing.s200,
        color: theme.bgSurfaceSunken,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: progress.clamp(0, 1),
          child: Container(
            decoration: BoxDecoration(
              color: active ? theme.actionPrimaryDefault : theme.borderStrong,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
        ),
      ),
    );
  }
}
