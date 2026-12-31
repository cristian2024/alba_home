import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Cabecera de las pantallas de la agenda, de 72 de alto: volver o cerrar,
/// título, resumen, algo centrado en la pantalla y una acción a la derecha.
class AgendaHeader extends StatelessWidget {
  const AgendaHeader({
    super.key,
    required this.title,
    this.subtitle = '',
    this.leading,
    this.leadingLabel = '',
    this.onLeading,
    this.center,
    this.action,
    this.content,
    this.top = 0,
    this.isNight = false,
  });

  final String title;
  final String subtitle;

  /// Con [onLeading], un botón de 72 delante del título.
  final AppIconData? leading;
  final String leadingLabel;
  final VoidCallback? onLeading;

  /// Centrado en la pantalla, no en el hueco que queda (el selector de 10.3).
  final Widget? center;
  final Widget? action;

  /// En lugar del título y el resumen (el campo de 10.4 con el teclado).
  final Widget? content;

  /// Separación del borde: 4 en las que llevan una acción de 72.
  final double top;

  /// En ámbar sobre negro (posponer de noche).
  final bool isNight;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color titleColor = isNight
        ? AppNightColors.textPrimary
        : theme.textPrimary;
    final Color subtitleColor = isNight
        ? AppNightColors.textSecondary
        : theme.textSecondary;
    final AppIconData? leadingIcon = leading;
    final Widget? middle = content;
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: SizedBox(
        height: AppSizes.controlLarge,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(
                left: leadingIcon == null ? AppSpacing.s800 : AppSpacing.s200,
                right: AppSpacing.s800,
              ),
              child: Row(
                children: <Widget>[
                  if (leadingIcon != null) ...<Widget>[
                    AppIconButton(
                      icon: leadingIcon,
                      semanticLabel: leadingLabel,
                      variant: isNight
                          ? AppButtonVariant.night
                          : AppButtonVariant.ghost,
                      onPressed: onLeading,
                    ),
                    const SizedBox(width: AppSpacing.s200),
                  ],
                  if (middle != null)
                    Expanded(child: middle)
                  else ...<Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTypography.title.copyWith(color: titleColor),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s500),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          color: subtitleColor,
                        ),
                      ),
                    ),
                  ],
                  if (action != null) const SizedBox(width: AppSpacing.s400),
                  ?action,
                ],
              ),
            ),
            ?center,
          ],
        ),
      ),
    );
  }
}
