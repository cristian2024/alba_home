import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Minutos y segundos con dos ruedas y dos puntos entre ellas (05.3).
class KitchenDurationWheels extends StatelessWidget {
  const KitchenDurationWheels({
    super.key,
    required this.minutes,
    required this.seconds,
    required this.onMinutesChanged,
    required this.onSecondsChanged,
    required this.minutesUnit,
    required this.secondsUnit,
    required this.minutesLabel,
    required this.secondsLabel,
  });

  /// De 0 a [maxMinutes].
  final int minutes;

  /// De 0 a 59.
  final int seconds;
  final ValueChanged<int> onMinutesChanged;
  final ValueChanged<int> onSecondsChanged;

  /// Las unidades encima de cada rueda («min», «seg»).
  final String minutesUnit;
  final String secondsUnit;

  /// Lo que se lee de cada rueda con el lector de pantalla.
  final String minutesLabel;
  final String secondsLabel;

  /// Lo más que da la rueda de minutos.
  static const int maxMinutes = 99;

  /// Las dos ruedas y los dos puntos entre ellas.
  static const double width = 2 * AppWheelPicker.width + colonWidth;
  static const double colonWidth = AppSpacing.s800;

  /// Los dos puntos, a la altura de la cifra elegida.
  static const double colonTop = 100;

  static final List<String> _seconds = <String>[
    for (int value = 0; value < 60; value++) value < 10 ? '0$value' : '$value',
  ];

  static final List<String> _minutes = <String>[
    for (int value = 0; value <= maxMinutes; value++)
      value < 10 ? '0$value' : '$value',
  ];

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle unitStyle = AppTypography.label.copyWith(
      color: theme.textSecondary,
    );
    final AppTone tone = AppToneScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Wheel(
          unit: minutesUnit,
          unitStyle: unitStyle,
          child: AppWheelPicker(
            values: _minutes,
            selectedIndex: minutes,
            onChanged: onMinutesChanged,
            semanticLabel: minutesLabel,
            tone: tone,
            loop: true,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: colonTop),
          child: SizedBox(
            width: colonWidth,
            child: ExcludeSemantics(
              child: Text(
                ':',
                textAlign: TextAlign.center,
                style: AppTypography.clockMedium.copyWith(
                  color: theme.textPrimary,
                ),
              ),
            ),
          ),
        ),
        _Wheel(
          unit: secondsUnit,
          unitStyle: unitStyle,
          child: AppWheelPicker(
            values: _seconds,
            selectedIndex: seconds,
            onChanged: onSecondsChanged,
            semanticLabel: secondsLabel,
            tone: tone,
            loop: true,
          ),
        ),
      ],
    );
  }
}

/// Una rueda con su unidad encima («min», «seg»).
class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.unit,
    required this.unitStyle,
    required this.child,
  });

  final String unit;
  final TextStyle unitStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: AppWheelPicker.width,
    child: Column(
      children: <Widget>[
        ExcludeSemantics(
          child: SizedBox(
            height: AppSpacing.s500,
            child: Text(unit, style: unitStyle),
          ),
        ),
        const SizedBox(height: AppSpacing.s200),
        child,
      ],
    ),
  );
}
