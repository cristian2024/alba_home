import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// «Ver todos»: la ficha que abre la lista cuando algún tiempo guardado no
/// cabe. Mide lo mismo que las demás, pero con borde y texto ámbar y una
/// flecha, para que se vea que lleva a otra pantalla. Sin el lavado ámbar,
/// que es de la ficha elegida.
class KitchenShowAllChip extends StatelessWidget {
  const KitchenShowAllChip({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;

  /// Dice además cuántos hay: escrito, el número ensancharía la ficha y
  /// dejaría fuera otra en 05.3.
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color brandColor = theme.textBrand;
    return AppPressable(
      onTap: onTap,
      color: theme.bgSurfaceRaised,
      pressedColor: theme.bgSurfacePressed,
      borderColor: theme.borderBrand,
      borderRadius: BorderRadius.circular(AppRadii.full),
      semanticLabel: semanticLabel,
      child: SizedBox(
        height: AppSizes.controlLarge,
        child: Padding(
          // La flecha ya trae aire a su derecha: con menos margen queda centrada
          // y en el Huawei cabe junto a «Huevo pasado» en 05.3.
          padding: const EdgeInsets.only(
            left: AppSpacing.s500,
            right: AppSpacing.s300,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                style: AppTypography.labelLarge.copyWith(color: brandColor),
              ),
              const SizedBox(width: AppSpacing.s100),
              AppIcon(AppIcons.chevronRight, color: brandColor),
            ],
          ),
        ),
      ),
    );
  }
}
