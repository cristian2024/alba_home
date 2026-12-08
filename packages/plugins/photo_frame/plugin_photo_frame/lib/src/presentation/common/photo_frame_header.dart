import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Cabecera de las pantallas de fotos: volver, título y un resumen a su
/// derecha, en la misma línea de base (06.1 y 06.2), y una acción opcional
/// en el extremo derecho ([trailing]).
class PhotoFrameHeader extends StatelessWidget {
  const PhotoFrameHeader({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    this.summary,
    this.trailing,
  });

  final String title;
  final String? summary;
  final String backLabel;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final String? summary = this.summary;
    final Widget? trailing = this.trailing;
    return SizedBox(
      height: AppSizes.controlLarge,
      child: Row(
        children: <Widget>[
          const SizedBox(width: AppSpacing.s200),
          AppIconButton(
            icon: AppIcons.chevronLeft,
            semanticLabel: backLabel,
            variant: AppButtonVariant.ghost,
            onPressed: onBack,
          ),
          const SizedBox(width: AppSpacing.s200),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: AppSpacing.s400,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(title, style: AppTypography.title.copyWith(color: theme.textPrimary)),
                ),
                if (summary != null)
                  Flexible(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(color: theme.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AppSpacing.s400),
            trailing,
            const SizedBox(width: AppLayout.margin),
          ],
        ],
      ),
    );
  }
}
