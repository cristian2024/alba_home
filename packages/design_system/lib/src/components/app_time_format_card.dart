import 'package:flutter/widgets.dart';

import '../tokens/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_icon.dart';
import 'app_pressable.dart';

/// Ficha para elegir cómo se escriben las horas (`Time/Format/*`), de 152 de
/// alto: la misma hora escrita de esa manera y su nombre. La elegida lleva
/// lavado y borde ámbar y una marca.
class AppTimeFormatCard extends StatelessWidget {
  const AppTimeFormatCard({
    super.key,
    required this.sample,
    required this.label,
    required this.selected,
    required this.onTap,
    this.samplePeriod,
  });

  /// «18:30» o «6:30».
  final String sample;

  /// «p. m.», más pequeño, con 12 horas.
  final String? samplePeriod;

  /// «24 horas».
  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const double height = 152;
  static const double _checkSize = 28;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final String? periodText = samplePeriod;
    return AppPressable(
      onTap: onTap,
      color: selected ? theme.bgBrandSubtle : theme.bgSurfaceRaised,
      pressedColor: selected ? theme.bgBrandMuted : theme.bgSurfacePressed,
      borderColor: selected ? theme.borderBrand : theme.borderDefault,
      borderRadius: BorderRadius.circular(AppRadii.large),
      semanticLabel: <String>['$label, $sample', ?periodText].join(' '),
      selected: selected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s600),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s400,
                  children: <Widget>[
                    Text.rich(
                      TextSpan(
                        text: sample,
                        children: <InlineSpan>[
                          if (periodText != null)
                            TextSpan(
                              text: ' $periodText',
                              style: AppTypography.labelLarge,
                            ),
                        ],
                      ),
                      style: AppTypography.clockSmall.copyWith(
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      label,
                      style: AppTypography.labelLarge.copyWith(
                        color: selected
                            ? theme.textOnBrandSubtle
                            : theme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                AppIcon(
                  AppIcons.check,
                  size: _checkSize,
                  color: theme.textBrand,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
