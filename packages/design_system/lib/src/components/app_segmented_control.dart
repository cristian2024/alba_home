import 'package:flutter/widgets.dart';

import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_pressable.dart';

/// Selector de una entre pocas opciones (`Agenda/Kind/*`, `Time/Period/*`):
/// píldora hundida de 48 con un tramo de [segmentWidth] por opción y la elegida con lavado y borde ámbar.
class AppSegmentedControl extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.segmentWidth = kindSegmentWidth,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Ancho de cada tramo.
  final double segmentWidth;

  /// El de `Agenda/Kind/*`.
  static const double kindSegmentWidth = 160;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final BorderRadius radius = BorderRadius.circular(AppRadii.full);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.bgSurfaceSunken,
        borderRadius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int index = 0; index < labels.length; index++)
            AppPressable(
              onTap: () => onChanged(index),
              color: index == selectedIndex ? theme.bgBrandSubtle : null,
              pressedColor: index == selectedIndex
                  ? theme.bgBrandMuted
                  : theme.bgSurfacePressed,
              borderColor: index == selectedIndex ? theme.borderBrand : null,
              borderRadius: radius,
              semanticLabel: labels[index],
              selected: index == selectedIndex,
              child: SizedBox(
                width: segmentWidth,
                height: AppSizes.controlMedium,
                child: Center(
                  child: Text(
                    labels[index],
                    maxLines: 1,
                    style: AppTypography.label.copyWith(
                      color: index == selectedIndex
                          ? theme.textOnBrandSubtle
                          : theme.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
