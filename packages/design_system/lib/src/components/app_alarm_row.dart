import 'package:flutter/widgets.dart';

import '../tokens/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_button.dart';
import 'app_clock_time.dart';
import 'app_full_screen_alert.dart';
import 'app_icon.dart';
import 'app_pressable.dart';
import 'app_switch.dart';

/// Fila de alarma (`Alarm/Row/*`), de 96 de alto y radio 16: hora de 56,
/// nombre, días y cuándo suena, e interruptor. Desactivada, la hora va en
/// terciario y el nombre en secundario. Tocar la fila la abre para editar.
/// Recién eliminada va hundida, con [undo] en lugar del interruptor.
class AppAlarmRow extends StatelessWidget {
  const AppAlarmRow({
    super.key,
    required this.time,
    required this.label,
    required this.detail,
    required this.enabled,
    required this.onEnabledChanged,
    required this.onTap,
    this.semanticLabel,
    this.period,
    this.blocked = false,
    this.undo,
  });

  /// Hora ya formateada («06:30»).
  final String time;

  /// «a. m.» o «p. m.», pequeño junto a la hora, si es de 12 horas. Las cifras
  /// van entonces a la derecha, para que los periodos queden en columna.
  final String? period;
  final String label;

  /// «Lun a vie · suena en 7 h 13 min».
  final String detail;
  final bool enabled;
  final ValueChanged<bool>? onEnabledChanged;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Android bloqueó las alarmas (03.7): el detalle va en rojo y un escudo
  /// sustituye al interruptor, que no sirve de nada hasta dar el permiso.
  final bool blocked;

  /// «Deshacer», mientras se puede recuperar una alarma eliminada. Con él, la
  /// fila no se pulsa ni tiene interruptor.
  final AppAlertAction? undo;

  static const double height = 96;

  /// Hueco del botón [undo], que va encima como control aparte.
  static const double _undoWidth = 152;
  static const double _timeWidth = 160;

  /// Hueco de la hora con su periodo; el nombre empieza después.
  static const double _timeWithPeriodWidth = 232;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color dangerColor = theme.textDanger;
    final Color secondaryColor = theme.textSecondary;
    final String? periodText = period;
    final String rowLabel =
        semanticLabel ??
        <String>[
          <String>[time, ?periodText].join(' '),
          label,
          detail,
        ].join(', ');
    final AppAlertAction? undoAction = undo;
    final bool isActive = enabled && undoAction == null;
    final BorderRadius radius = BorderRadius.circular(AppRadii.large);
    final Widget content = SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.s600,
          right: AppSpacing.s600,
        ),
        child: Row(
          children: <Widget>[
            if (periodText == null) ...<Widget>[
              SizedBox(
                width: _timeWidth,
                child: AppClockTime(
                  time,
                  size: AppClockSize.small,
                  dimmed: !isActive,
                ),
              ),
              const SizedBox(width: AppSpacing.s800),
            ] else
              SizedBox(
                width: _timeWithPeriodWidth,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: AppSpacing.s150,
                  children: <Widget>[
                    SizedBox(
                      width: _timeWidth,
                      child: Align(
                        alignment: Alignment.centerRight,
                        heightFactor: 1,
                        child: AppClockTime(
                          time,
                          size: AppClockSize.small,
                          dimmed: !isActive,
                        ),
                      ),
                    ),
                    Text(
                      periodText,
                      maxLines: 1,
                      style: AppTypography.label.copyWith(
                        color: isActive ? secondaryColor : theme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      color: isActive ? theme.textPrimary : secondaryColor,
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: blocked ? dangerColor : secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            // Hueco del interruptor o del botón, que va encima como control aparte.
            SizedBox(width: undoAction == null ? AppSwitch.width : _undoWidth),
          ],
        ),
      ),
    );
    if (undoAction != null) {
      return Stack(
        children: <Widget>[
          Semantics(
            container: true,
            label: rowLabel,
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.bgSurfaceSunken,
                borderRadius: radius,
                border: Border.all(color: theme.borderDefault),
              ),
              child: content,
            ),
          ),
          Positioned(
            right: AppSpacing.s600,
            top: (height - AppSizes.controlMedium) / 2,
            // Nodo propio: sin él, el lector lo funde con toda la fila.
            child: Semantics(
              container: true,
              child: AppButton(
                label: undoAction.label,
                icon: undoAction.icon,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.standard,
                semanticLabel: undoAction.semanticLabel,
                onPressed: undoAction.onPressed,
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      children: <Widget>[
        AppPressable(
          onTap: onTap,
          color: theme.bgSurfaceRaised,
          pressedColor: theme.bgSurfacePressed,
          borderColor: theme.borderDefault,
          borderRadius: radius,
          semanticLabel: rowLabel,
          child: content,
        ),
        Positioned(
          right: AppSpacing.s600,
          top: (height - AppSwitch.height) / 2,
          child: blocked
              ? SizedBox(
                  width: AppSwitch.width,
                  height: AppSwitch.height,
                  child: Center(
                    child: AppIcon(
                      AppIcons.shieldAlert,
                      size: AppSizes.iconLarge,
                      color: dangerColor,
                    ),
                  ),
                )
              : AppSwitch(
                  value: enabled,
                  onChanged: onEnabledChanged,
                  semanticLabel: label,
                ),
        ),
      ],
    );
  }
}
