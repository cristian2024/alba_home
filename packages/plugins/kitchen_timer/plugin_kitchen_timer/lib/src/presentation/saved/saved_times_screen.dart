import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_format.dart';
import '../common/kitchen_header.dart';
import '../common/kitchen_saved_chip.dart';
import '../kitchen/kitchen_cubit.dart';

/// Para qué se abre [SavedTimesScreen].
enum SavedTimesPurpose {
  /// Desde la cocina vacía (05.1): tocar uno empieza a contar.
  start,

  /// Desde «Nuevo temporizador» (05.3): tocar uno lo elige.
  choose,
}

/// Lo que [SavedTimesScreen] recibe en el `extra` de su ruta.
class SavedTimesRequest {
  const SavedTimesRequest({required this.purpose, this.selectedId});

  final SavedTimesPurpose purpose;
  final String? selectedId;
}

/// «Tiempos guardados»: todos, del más reciente al más antiguo, cuando no
/// caben en las dos filas de 05.1 y 05.3 (la ficha «Ver todos»). Se
/// desplaza en vertical, que no choca con deslizar entre modos.
///
/// Tocar uno avisa con [onChoose] (quien la abre decide si empieza o lo
/// elige); mantenerlo pulsado lo edita, como en las fichas de siempre.
class SavedTimesScreen extends StatelessWidget {
  const SavedTimesScreen({
    super.key,
    required this.purpose,
    required this.onChoose,
    required this.onEditSaved,
    required this.onClose,
    this.selectedId,
  });

  final SavedTimesPurpose purpose;

  /// El id del tiempo tocado.
  final ValueChanged<String> onChoose;
  final ValueChanged<String> onEditSaved;
  final VoidCallback onClose;

  /// El elegido ahora en «Nuevo temporizador», que sale marcado.
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$es strings = kitchenStrings.kitchen;
    final KitchenTranslations$kitchen$allSaved$es allStrings = strings.allSaved;
    final AppThemeColors theme = AppThemeColors.of(context);
    final bool starts = purpose == SavedTimesPurpose.start;
    return BlocBuilder<KitchenCubit, KitchenViewState>(
      buildWhen: (KitchenViewState previous, KitchenViewState current) =>
          previous.snapshot.savedTimes != current.snapshot.savedTimes,
      builder: (BuildContext context, KitchenViewState state) {
        final List<SavedTime> savedTimes = state.snapshot.savedTimes;
        return Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                KitchenHeader(
                  title: allStrings.title,
                  closeLabel: allStrings.close,
                  onClose: onClose,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s800,
                    AppSpacing.s200,
                    AppSpacing.s800,
                    0,
                  ),
                  child: Text(
                    starts ? allStrings.hintStart : allStrings.hintChoose,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: theme.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s800,
                      AppSpacing.s500,
                      AppSpacing.s800,
                      AppSpacing.s800,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.s400,
                      runSpacing: AppSpacing.s400,
                      children: <Widget>[
                        for (final SavedTime time in savedTimes)
                          KitchenSavedChip(
                            label: time.name,
                            duration: KitchenFormat.duration(time.duration),
                            selected: time.id == selectedId,
                            semanticLabel: starts
                                ? strings.savedSemantic(
                                    name: time.name,
                                    duration: KitchenFormat.duration(
                                      time.duration,
                                    ),
                                  )
                                : strings.newScreen.savedSemantic(
                                    name: time.name,
                                    duration: KitchenFormat.duration(
                                      time.duration,
                                    ),
                                  ),
                            onTap: () => onChoose(time.id),
                            onLongPress: () => onEditSaved(time.id),
                            longPressHint: strings.editSaved.editHint,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
