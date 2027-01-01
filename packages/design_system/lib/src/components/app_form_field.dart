import 'package:flutter/widgets.dart';

import '../tokens/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_icon.dart';
import 'app_pressable.dart';
import 'app_switch.dart';

/// Campo de hora (`Agenda/Field/Time`), de 72 de alto: título, hora en
/// Display y *chevron* («Empieza · 15:00»).
class AppTimeField extends StatelessWidget {
  const AppTimeField({
    super.key,
    required this.label,
    required this.time,
    required this.onTap,
    this.period,
  });

  final String label;

  /// Hora ya formateada («15:00»).
  final String time;

  /// «a. m.» o «p. m.», más pequeño, si la hora es de 12 horas.
  final String? period;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final String? periodText = period;
    return AppPressable(
      onTap: onTap,
      color: theme.bgSurfaceRaised,
      pressedColor: theme.bgSurfacePressed,
      borderColor: theme.borderDefault,
      borderRadius: BorderRadius.circular(AppRadii.large),
      semanticLabel: <String>['$label, $time', ?periodText].join(' '),
      child: SizedBox(
        height: AppSizes.controlLarge,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.s500,
            right: AppSpacing.s600,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: AppSpacing.s150,
                children: <Widget>[
                  Text(
                    time,
                    maxLines: 1,
                    style: AppTypography.display.copyWith(
                      color: theme.textPrimary,
                    ),
                  ),
                  if (periodText != null)
                    Text(
                      periodText,
                      maxLines: 1,
                      style: AppTypography.label.copyWith(
                        color: theme.textSecondary,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.s300),
              AppIcon(AppIcons.chevronRight, color: theme.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo con interruptor (`Agenda/Field/Switch` y `Switch-Detail`), de 72 de
/// alto: título, detalle opcional e interruptor. Se pulsa entero.
class AppSwitchField extends StatelessWidget {
  const AppSwitchField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.detail,
  });

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final String? below = detail;
    return AppPressable(
      onTap: () => onChanged(!value),
      color: theme.bgSurfaceRaised,
      pressedColor: theme.bgSurfacePressed,
      borderColor: theme.borderDefault,
      borderRadius: BorderRadius.circular(AppRadii.large),
      semanticLabel: below == null ? label : '$label, $below',
      toggled: value,
      child: SizedBox(
        height: AppSizes.controlLarge,
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.s500,
            right: AppSpacing.s300,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s50,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLarge.copyWith(
                        color: theme.textPrimary,
                      ),
                    ),
                    if (below != null)
                      Text(
                        below,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: theme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              AppSwitch(
                value: value,
                onChanged: onChanged,
                semanticLabel: label,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
