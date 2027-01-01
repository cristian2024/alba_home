import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_format.dart';
import '../common/kitchen_header.dart';
import '../common/kitchen_timer_card.dart';
import '../kitchen/kitchen_cubit.dart';

/// El aviso de los terminados, a pantalla completa: uno (05.5) o varios
/// (05.6). Se cierra sola cuando no queda ninguno terminado.
///
/// Solo se cierra cuando está delante, como la batería crítica: cerrarse con
/// otra pantalla encima quitaría la de encima.
class FinishedScreen extends StatefulWidget {
  const FinishedScreen({
    super.key,
    required this.wallClock,
    required this.onClose,
  });

  final WallClock wallClock;
  final VoidCallback onClose;

  @override
  State<FinishedScreen> createState() => _FinishedScreenState();
}

class _FinishedScreenState extends State<FinishedScreen> {
  /// Ya pidió cerrarse: no lo pide dos veces.
  bool _closing = false;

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

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<KitchenCubit, KitchenViewState>(
        builder: (BuildContext context, KitchenViewState state) {
          if (state.snapshot.finished.isEmpty) {
            _closeWhenInFront(context);
            return const Scaffold(body: SizedBox.shrink());
          }
          return Scaffold(
            body: SafeArea(
              child: FinishedView(state: state, wallClock: widget.wallClock),
            ),
          );
        },
      );
}

/// Los terminados: uno a pantalla completa con «Añadir 1 min» y «Detener»
/// (05.5) o varios en tarjetas con ✓ y «Parar los dos» (05.6). La usan el
/// aviso y la cocina.
class FinishedView extends StatelessWidget {
  const FinishedView({super.key, required this.state, required this.wallClock});

  final KitchenViewState state;
  final WallClock wallClock;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$finished$es finishedStrings =
        kitchenStrings.kitchen.finished;
    final KitchenCubit cubit = context.read<KitchenCubit>();
    final List<KitchenTimer> finished = state.snapshot.finished;
    if (finished.length == 1) {
      final KitchenTimer timer = finished.single;
      final String name = KitchenFormat.name(timer.name);
      return AppFullScreenAlert(
        icon: AppIcons.timer,
        title: KitchenFormat.readyTitle(timer.name),
        subtitle: KitchenFormat.finishedMessage(timer, wallClock),
        variant: AppToneScope.of(context) == AppTone.night
            ? AppFullScreenVariant.night
            : AppFullScreenVariant.normal,
        secondary: AppAlertAction(
          label: finishedStrings.addMinute,
          icon: AppIcons.plus,
          semanticLabel: finishedStrings.addMinuteSemantic(name: name),
          onPressed: () => cubit.addMinute(timer.id),
        ),
        primary: AppAlertAction(
          label: finishedStrings.stop,
          icon: AppIcons.x,
          semanticLabel: finishedStrings.stopSemantic(name: name),
          onPressed: () => cubit.dismiss(timer.id),
        ),
      );
    }
    return _ManyFinished(state: state, finished: finished);
  }
}

/// 05.6: las tarjetas terminadas y «Parar los dos» a su lado. Con tres o
/// más, «Parar todos» sube a la cabecera y las tarjetas se deslizan.
class _ManyFinished extends StatelessWidget {
  const _ManyFinished({required this.state, required this.finished});

  /// Entre la última tarjeta y «Parar los dos».
  static const double buttonGap = 36;

  final KitchenViewState state;
  final List<KitchenTimer> finished;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$finished$es finishedStrings =
        kitchenStrings.kitchen.finished;
    final KitchenCubit cubit = context.read<KitchenCubit>();
    final bool two = finished.length == 2;
    final List<Widget> cards = <Widget>[
      for (final KitchenTimer timer in finished)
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
          title: KitchenFormat.finishedCount(finished.length),
          subtitle: two ? finishedStrings.hintTwo : finishedStrings.hintMany,
          brand: true,
          icon: AppIcons.bellRing,
          action: two
              ? null
              : AppButton(
                  label: finishedStrings.stopAll,
                  icon: AppIcons.x,
                  onPressed: cubit.dismissAll,
                ),
        ),
        const SizedBox(height: AppSpacing.s500),
        SizedBox(
          height: AppTimerCard.height,
          child: two
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s800,
                  ),
                  child: Row(
                    children: <Widget>[
                      ...cards
                          .expand(
                            (Widget card) => <Widget>[
                              card,
                              const SizedBox(width: AppSpacing.s400),
                            ],
                          )
                          .take(3),
                      // En una pantalla más estrecha que la de Penpot, se recorta.
                      const Flexible(child: SizedBox(width: buttonGap)),
                      AppButton(
                        label: finishedStrings.stopTwo,
                        icon: AppIcons.x,
                        onPressed: cubit.dismissAll,
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s800,
                  ),
                  itemCount: cards.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: AppSpacing.s400),
                  itemBuilder: (BuildContext context, int index) =>
                      cards[index],
                ),
        ),
      ],
    );
  }
}
