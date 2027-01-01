import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Cabecera de las pantallas de la cocina (72 de alto, a 4 del borde): cerrar
/// de 72 o un icono de marca, título, resumen y la acción principal de 72 a
/// la derecha, para tocarla con las manos ocupadas.
class KitchenHeader extends StatelessWidget {
  const KitchenHeader({
    super.key,
    required this.title,
    this.subtitle = '',
    this.brand = false,
    this.icon,
    this.closeLabel = '',
    this.onClose,
    this.action,
    this.content,
  });

  /// Sin [content], el título.
  final String title;
  final String subtitle;

  /// Título en color de marca (05.6, «Dos listos»).
  final bool brand;

  /// Icono de marca delante del título (la campana de 05.6).
  final AppIconData? icon;

  /// Con [onClose], una × de 72 delante del título (05.3 y 05.4).
  final String closeLabel;
  final VoidCallback? onClose;
  final Widget? action;

  /// En lugar del título y el resumen, ocupando su sitio (el campo de 05.4
  /// con el teclado abierto).
  final Widget? content;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final VoidCallback? close = onClose;
    final AppIconData? brandIcon = icon;
    final Widget? trailing = action;
    final Widget? middle = content;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        close == null ? AppSpacing.s800 : AppSpacing.s200,
        AppSpacing.s100,
        AppSpacing.s800,
        0,
      ),
      child: SizedBox(
        height: AppSizes.controlLarge,
        child: Row(
          children: <Widget>[
            if (close != null) ...<Widget>[
              AppIconButton(
                icon: AppIcons.x,
                semanticLabel: closeLabel,
                variant: AppButtonVariant.ghost,
                onPressed: close,
              ),
              const SizedBox(width: AppSpacing.s200),
            ],
            if (brandIcon != null) ...<Widget>[
              AppIcon(
                brandIcon,
                size: AppSizes.iconLarge,
                color: theme.textBrand,
              ),
              const SizedBox(width: AppSpacing.s300),
            ],
            if (middle != null) ...<Widget>[
              Expanded(child: middle),
              const SizedBox(width: AppSpacing.s400),
            ] else ...<Widget>[
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.title.copyWith(
                    color: brand ? theme.textBrand : theme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s400),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: theme.textSecondary,
                  ),
                ),
              ),
            ],
            ?trailing,
          ],
        ),
      ),
    );
  }
}
