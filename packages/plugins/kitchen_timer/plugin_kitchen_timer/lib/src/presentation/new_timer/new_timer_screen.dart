import 'dart:async';
import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kitchen_timer_domain/kitchen_timer_domain.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_chip_rows.dart';
import '../common/kitchen_format.dart';
import '../common/kitchen_header.dart';
import 'new_timer_cubit.dart';

/// Nuevo temporizador (05.3): minutos y segundos con ruedas, el nombre (abre
/// 05.4, el único sitio con teclado) y los tiempos guardados en fichas.
class NewTimerScreen extends StatelessWidget {
  const NewTimerScreen({super.key, required this.onClose, required this.onEditName});

  final VoidCallback onClose;

  /// Abre 05.4 con el nombre de ahora y devuelve el nuevo (`null`: sin
  /// cambios).
  final Future<String?> Function(String current) onEditName;

  /// Caben dos filas de fichas.
  static const int maxChips = 4;

  /// Ancho de la columna del nombre y los tiempos guardados.
  static const double sideWidth = 443;

  /// Entre las ruedas y esa columna. En una pantalla más estrecha que la de
  /// Penpot se recorta hasta [minSideGap] antes que la columna, para que las
  /// cuatro fichas sigan cabiendo en dos filas.
  static const double sideGap = AppSpacing.s600;
  static const double minSideGap = AppSpacing.s200;

  /// Las dos ruedas y los dos puntos entre ellas.
  static const double wheelsWidth = 2 * AppWheelPicker.width + AppSpacing.s800;

  static final List<String> _seconds = <String>[
    for (int value = 0; value < 60; value++) value < 10 ? '0$value' : '$value',
  ];

  static final List<String> _minutes = <String>[
    for (int value = 0; value <= NewTimerCubit.maxMinutes; value++) value < 10 ? '0$value' : '$value',
  ];

  Future<void> _start(BuildContext context) async {
    if (await context.read<NewTimerCubit>().start()) {
      onClose();
    }
  }

  Future<void> _editName(BuildContext context) async {
    final NewTimerCubit cubit = context.read<NewTimerCubit>();
    final String? name = await onEditName(cubit.state.name);
    if (name != null && !cubit.isClosed) {
      cubit.setName(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$newScreen$es screenStrings = kitchenStrings.kitchen.newScreen;
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle unitStyle = AppTypography.label.copyWith(color: theme.textSecondary);
    final AppTone tone = AppToneScope.of(context);
    return BlocBuilder<NewTimerCubit, NewTimerState>(
      builder: (BuildContext context, NewTimerState state) {
        final NewTimerCubit cubit = context.read<NewTimerCubit>();
        return Scaffold(
          // Debajo de 05.4, con el teclado fuera: que no se encoja.
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                KitchenHeader(
                  title: screenStrings.title,
                  closeLabel: screenStrings.close,
                  onClose: onClose,
                  action: AppButton(
                    label: screenStrings.start,
                    icon: AppIcons.play,
                    onPressed: state.canStart ? () => unawaited(_start(context)) : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s1000, AppSpacing.s200, AppSpacing.s800, 0),
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      final double spare = constraints.maxWidth - wheelsWidth;
                      final double side = math.min(sideWidth, spare - minSideGap);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _Wheel(
                            unit: screenStrings.minutes,
                            unitStyle: unitStyle,
                            child: AppWheelPicker(
                              values: _minutes,
                              selectedIndex: state.minutes,
                              onChanged: cubit.setMinutes,
                              semanticLabel: screenStrings.minutesWheel,
                              tone: tone,
                              loop: true,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 100),
                            child: SizedBox(
                              width: AppSpacing.s800,
                              child: ExcludeSemantics(
                                child: Text(
                                  ':',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.clockMedium.copyWith(color: theme.textPrimary),
                                ),
                              ),
                            ),
                          ),
                          _Wheel(
                            unit: screenStrings.seconds,
                            unitStyle: unitStyle,
                            child: AppWheelPicker(
                              values: _seconds,
                              selectedIndex: state.seconds,
                              onChanged: cubit.setSeconds,
                              semanticLabel: screenStrings.secondsWheel,
                              tone: tone,
                              loop: true,
                            ),
                          ),
                          SizedBox(width: math.min(sideGap, spare - side)),
                          SizedBox(
                            width: side,
                            child: Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.s100),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  AppSettingsField(
                                    label: screenStrings.name,
                                    value: state.name.isEmpty ? screenStrings.noName : state.name,
                                    onTap: () => unawaited(_editName(context)),
                                  ),
                                  const SizedBox(height: AppSpacing.s500),
                                  Text(screenStrings.savedTimes, style: unitStyle),
                                  const SizedBox(height: AppSpacing.s200),
                                  SizedBox(
                                    width: side,
                                    child: KitchenChipRows(
                                      perRow: KitchenChipRowsLimits.perRow,
                                      maxRows: KitchenChipRowsLimits.maxRows,
                                      spacing: AppSpacing.s400,
                                      runSpacing: AppSpacing.s400,
                                      children: <Widget>[
                                        for (final SavedTime time in state.savedTimes.take(maxChips))
                                          AppSavedChip(
                                            label: time.name,
                                            duration: KitchenFormat.duration(time.duration),
                                            selected: state.isSelected(time),
                                            semanticLabel: screenStrings.savedSemantic(
                                              name: time.name,
                                              duration: KitchenFormat.duration(time.duration),
                                            ),
                                            onTap: () => cubit.choose(time),
                                          ),
                                      ],
                                    ),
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

/// Una rueda con su unidad encima («min», «seg»).
class _Wheel extends StatelessWidget {
  const _Wheel({required this.unit, required this.unitStyle, required this.child});

  final String unit;
  final TextStyle unitStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: AppWheelPicker.width,
        child: Column(
          children: <Widget>[
            ExcludeSemantics(child: SizedBox(height: AppSpacing.s500, child: Text(unit, style: unitStyle))),
            const SizedBox(height: AppSpacing.s200),
            child,
          ],
        ),
      );
}
