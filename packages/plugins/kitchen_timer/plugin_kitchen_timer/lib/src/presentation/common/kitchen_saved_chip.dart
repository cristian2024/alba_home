import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Ficha de un tiempo guardado que, además de tocarse, se mantiene pulsada
/// para editarla o borrarla.
class KitchenSavedChip extends StatelessWidget {
  const KitchenSavedChip({
    super.key,
    required this.label,
    required this.duration,
    required this.semanticLabel,
    required this.onTap,
    required this.onLongPress,
    required this.longPressHint,
    this.selected = false,
  });

  final String label;

  /// Duración ya formateada («7 min»).
  final String duration;
  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// Lo que hace mantenerla pulsada, para el lector de pantalla.
  final String longPressHint;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
        onLongPress: onLongPress,
        onLongPressHint: longPressHint,
        child: GestureDetector(
          onLongPress: onLongPress,
          child: AppSavedChip(
            label: label,
            duration: duration,
            selected: selected,
            semanticLabel: semanticLabel,
            onTap: onTap,
          ),
        ),
      );
}
