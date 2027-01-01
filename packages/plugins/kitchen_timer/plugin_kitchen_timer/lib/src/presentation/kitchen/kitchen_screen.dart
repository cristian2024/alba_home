import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_chip_rows.dart';
import '../common/kitchen_format.dart';
import '../common/kitchen_header.dart';
import '../common/kitchen_layout.dart';
import '../common/kitchen_saved_chip.dart';
import '../common/kitchen_show_all_chip.dart';
import '../common/kitchen_timer_card.dart';
import '../finished/finished_screen.dart';
import 'kitchen_cubit.dart';

/// La cocina, la pantalla del modo: sin temporizadores con los tiempos
/// guardados (05.1), uno en grande (05.2b) o varios en tarjetas (05.2). Si
/// alguno terminó, enseña los terminados (05.5 y 05.6).
class KitchenScreen extends StatelessWidget {
  const KitchenScreen({
    super.key,
    required this.wallClock,
    required this.onCreate,
    required this.onEditSaved,
    required this.onShowAllSaved,
  });

  final WallClock wallClock;
  final VoidCallback onCreate;

  /// Abre «Editar tiempo» con el tiempo guardado de ese id (mantener pulsada
  /// su ficha).
  final ValueChanged<String> onEditSaved;

  /// Abre «Tiempos guardados» y devuelve el id del tocado (`null`: ninguno).
  final Future<String?> Function() onShowAllSaved;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<KitchenCubit, KitchenViewState>(
        builder: (BuildContext context, KitchenViewState state) {
          final List<KitchenTimer> cards = state.cards;
          final Widget body;
          if (state.snapshot.finished.isNotEmpty) {
            body = FinishedView(state: state, wallClock: wallClock);
          } else if (cards.isEmpty) {
            body = _EmptyKitchen(
              savedTimes: state.snapshot.savedTimes,
              onCreate: onCreate,
              onEditSaved: onEditSaved,
              onShowAllSaved: onShowAllSaved,
            );
          } else if (cards.length == 1 && state.stopped.isEmpty) {
            body = _SingleTimer(
              timer: cards.single,
              now: state.now,
              onCreate: onCreate,
            );
          } else {
            body = _TimerCards(state: state, cards: cards, onCreate: onCreate);
          }
          return Scaffold(body: SafeArea(child: body));
        },
      );
}

/// 05.1: «Nada en el fuego» y los tiempos guardados, que empiezan de un toque.
class _EmptyKitchen extends StatelessWidget {
  const _EmptyKitchen({
    required this.savedTimes,
    required this.onCreate,
    required this.onEditSaved,
    required this.onShowAllSaved,
  });

  /// Encima y debajo de «Nada en el fuego», como en Penpot. Si falta alto
  /// (la barra de estado), se recortan para no tapar los puntos de los modos.
  static const double emptyGap = 28;

  final List<SavedTime> savedTimes;
  final VoidCallback onCreate;
  final ValueChanged<String> onEditSaved;
  final Future<String?> Function() onShowAllSaved;

  /// Empieza el tiempo tocado en «Tiempos guardados».
  Future<void> _showAll(KitchenCubit cubit) async {
    final String? id = await onShowAllSaved();
    if (id == null || cubit.isClosed) {
      return;
    }
    for (final SavedTime time in cubit.state.snapshot.savedTimes) {
      if (time.id == id) {
        await cubit.start(time);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$es strings = kitchenStrings.kitchen;
    final KitchenTranslations$kitchen$allSaved$es allStrings = strings.allSaved;
    final AppThemeColors theme = AppThemeColors.of(context);
    final KitchenCubit cubit = context.read<KitchenCubit>();
    return Column(
      children: <Widget>[
        KitchenHeader(
          title: strings.title,
          action: AppButton(
            label: strings.otherTime,
            icon: AppIcons.plus,
            onPressed: onCreate,
          ),
        ),
        const Flexible(child: SizedBox(height: emptyGap)),
        Text(
          strings.empty.title,
          textAlign: TextAlign.center,
          style: AppTypography.display.copyWith(color: theme.textPrimary),
        ),
        const SizedBox(height: AppSpacing.s200),
        Text(
          strings.empty.hint,
          textAlign: TextAlign.center,
          style: AppTypography.bodyLarge.copyWith(color: theme.textSecondary),
        ),
        const Flexible(child: SizedBox(height: emptyGap)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s800),
          child: KitchenChipRows(
            perRow: KitchenChipRowsLimits.perRow,
            maxRows: KitchenChipRowsLimits.maxRows,
            spacing: AppSpacing.s400,
            runSpacing: AppSpacing.s400,
            more: KitchenShowAllChip(
              label: allStrings.more,
              semanticLabel: allStrings.moreSemantic(n: savedTimes.length),
              onTap: () => unawaited(_showAll(cubit)),
            ),
            children: <Widget>[
              for (final SavedTime time in savedTimes)
                KitchenSavedChip(
                  label: time.name,
                  duration: KitchenFormat.duration(time.duration),
                  semanticLabel: strings.savedSemantic(
                    name: time.name,
                    duration: KitchenFormat.duration(time.duration),
                  ),
                  onTap: () => cubit.start(time),
                  onLongPress: () => onEditSaved(time.id),
                  longPressHint: strings.editSaved.editHint,
                ),
            ],
          ),
        ),
        const SizedBox(height: KitchenLayout.modeDotsClearance),
      ],
    );
  }
}

/// 05.2b: un solo temporizador, con la cuenta atrás de 160.
class _SingleTimer extends StatelessWidget {
  const _SingleTimer({
    required this.timer,
    required this.now,
    required this.onCreate,
  });

  /// Ancho de la barra de progreso de Penpot.
  static const double trackWidth = 571;

  /// Separación entre pausa y detener: la × queda aparte para no pulsarla sin
  /// querer.
  static const double stopGap = 48;

  /// Entre la barra y los botones. Como los demás huecos, se recorta si falta
  /// alto.
  static const double buttonsGap = 31;

  final KitchenTimer timer;
  final DateTime now;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$es strings = kitchenStrings.kitchen;
    final KitchenTranslations$kitchen$card$es cardStrings = strings.card;
    final KitchenCubit cubit = context.read<KitchenCubit>();
    final String name = KitchenFormat.name(timer.name);
    final bool paused = timer.isPaused;
    final Duration remaining = timer.remaining(now);
    return Column(
      children: <Widget>[
        KitchenHeader(
          title: name,
          subtitle: paused ? strings.paused : KitchenFormat.left(remaining),
          action: AppButton(
            label: strings.newTimer,
            icon: AppIcons.plus,
            variant: AppButtonVariant.secondary,
            onPressed: onCreate,
          ),
        ),
        const Flexible(child: SizedBox(height: AppSpacing.s200)),
        AppClockTime(
          KitchenFormat.countdown(remaining),
          size: AppClockSize.large,
          dimmed: paused,
          semanticLabel: KitchenFormat.spoken(remaining),
        ),
        const Flexible(child: SizedBox(height: AppSpacing.s600)),
        KitchenProgressTrack(
          progress: timer.progress(now),
          active: !paused,
          width: trackWidth,
        ),
        const Flexible(child: SizedBox(height: buttonsGap)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AppButton(
              label: cardStrings.addMinute,
              icon: AppIcons.plus,
              variant: AppButtonVariant.secondary,
              semanticLabel: cardStrings.addMinuteSemantic(name: name),
              onPressed: () => cubit.addMinute(timer.id),
            ),
            const SizedBox(width: AppSpacing.s400),
            AppIconButton(
              icon: paused ? AppIcons.play : AppIcons.pause,
              semanticLabel: paused
                  ? cardStrings.resume(name: name)
                  : cardStrings.pause(name: name),
              variant: AppButtonVariant.primary,
              onPressed: () =>
                  paused ? cubit.resume(timer.id) : cubit.pause(timer.id),
            ),
            const SizedBox(width: stopGap),
            AppIconButton(
              icon: AppIcons.x,
              semanticLabel: cardStrings.stop(name: name),
              variant: AppButtonVariant.ghost,
              onPressed: () => cubit.stop(timer.id, undoable: false),
            ),
          ],
        ),
        const SizedBox(height: KitchenLayout.modeDotsClearance),
      ],
    );
  }
}

/// 05.2: varias tarjetas. Hasta tres caben centradas; con más, se desliza.
class _TimerCards extends StatelessWidget {
  const _TimerCards({
    required this.state,
    required this.cards,
    required this.onCreate,
  });

  static const int fitting = 3;

  final KitchenViewState state;
  final List<KitchenTimer> cards;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$es strings = kitchenStrings.kitchen;
    final List<KitchenTimer> active = state.snapshot.active;
    final int paused = active
        .where((KitchenTimer timer) => timer.isPaused)
        .length;
    final List<Widget> tiles = <Widget>[
      for (final KitchenTimer timer in cards)
        KitchenTimerCard(
          key: ValueKey<String>(timer.id),
          timer: timer,
          state: state,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        KitchenHeader(
          title: strings.title,
          subtitle: KitchenFormat.summary(
            running: active.length - paused,
            paused: paused,
          ),
          action: AppButton(
            label: strings.newTimer,
            icon: AppIcons.plus,
            onPressed: onCreate,
          ),
        ),
        const SizedBox(height: AppSpacing.s500),
        SizedBox(
          height: AppTimerCard.height,
          child: cards.length <= fitting
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.s400,
                  children: tiles,
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s800,
                  ),
                  itemCount: tiles.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: AppSpacing.s400),
                  itemBuilder: (BuildContext context, int index) =>
                      tiles[index],
                ),
        ),
      ],
    );
  }
}
