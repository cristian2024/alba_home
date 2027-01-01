import 'dart:async';
import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_duration_wheels.dart';
import '../common/kitchen_header.dart';
import '../new_timer/new_timer_screen.dart';
import 'edit_saved_time_cubit.dart';

/// «Editar tiempo»: se abre manteniendo pulsada la ficha de un tiempo
/// guardado. Como 05.3, con las ruedas y el nombre, pero guarda en lugar de
/// empezar y, donde iban las fichas, deja borrarlo.
class EditSavedTimeScreen extends StatelessWidget {
  const EditSavedTimeScreen({
    super.key,
    required this.onClose,
    required this.onEditName,
  });

  final VoidCallback onClose;

  /// Abre 05.4 con el nombre de ahora y devuelve el nuevo (`null`: sin
  /// cambios).
  final Future<String?> Function(String current) onEditName;

  Future<void> _save(BuildContext context) async {
    if (await context.read<EditSavedTimeCubit>().save()) {
      onClose();
    }
  }

  Future<void> _delete(BuildContext context) async {
    await context.read<EditSavedTimeCubit>().delete();
    onClose();
  }

  Future<void> _editName(BuildContext context) async {
    final EditSavedTimeCubit cubit = context.read<EditSavedTimeCubit>();
    final String? name = await onEditName(cubit.state.name);
    if (name != null && name.trim().isNotEmpty && !cubit.isClosed) {
      cubit.setName(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$editSaved$es editStrings =
        kitchenStrings.kitchen.editSaved;
    final KitchenTranslations$kitchen$newScreen$es newStrings =
        kitchenStrings.kitchen.newScreen;
    return BlocBuilder<EditSavedTimeCubit, EditSavedTimeState>(
      builder: (BuildContext context, EditSavedTimeState state) {
        final EditSavedTimeCubit cubit = context.read<EditSavedTimeCubit>();
        return Scaffold(
          // Debajo de 05.4, con el teclado fuera: que no se encoja.
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                KitchenHeader(
                  title: editStrings.title,
                  closeLabel: editStrings.close,
                  onClose: onClose,
                  action: AppButton(
                    label: editStrings.save,
                    icon: AppIcons.check,
                    onPressed: state.canSave
                        ? () => unawaited(_save(context))
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s1000,
                    AppSpacing.s200,
                    AppSpacing.s800,
                    0,
                  ),
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                          final double spare =
                              constraints.maxWidth -
                              KitchenDurationWheels.width;
                          final double side = math.min(
                            NewTimerScreen.sideWidth,
                            spare - NewTimerScreen.minSideGap,
                          );
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              KitchenDurationWheels(
                                minutes: state.minutes,
                                seconds: state.seconds,
                                onMinutesChanged: cubit.setMinutes,
                                onSecondsChanged: cubit.setSeconds,
                                minutesUnit: newStrings.minutes,
                                secondsUnit: newStrings.seconds,
                                minutesLabel: newStrings.minutesWheel,
                                secondsLabel: newStrings.secondsWheel,
                              ),
                              SizedBox(
                                width: math.min(
                                  NewTimerScreen.sideGap,
                                  spare - side,
                                ),
                              ),
                              SizedBox(
                                width: side,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.s100,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      AppSettingsField(
                                        label: newStrings.name,
                                        value: state.name,
                                        onTap: () =>
                                            unawaited(_editName(context)),
                                      ),
                                      const SizedBox(height: AppSpacing.s500),
                                      AppButton(
                                        label: editStrings.delete,
                                        icon: AppIcons.trash,
                                        variant: AppButtonVariant.secondary,
                                        onPressed: state.missing
                                            ? null
                                            : () => unawaited(_delete(context)),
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
              ],
            ),
          ),
        );
      },
    );
  }
}
