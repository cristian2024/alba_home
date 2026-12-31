import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Ficha de 72 para elegir una opción («Cada mes», «1 h antes»), sin nada a la
/// derecha.
class AgendaChoiceChip extends StatelessWidget {
  const AgendaChoiceChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => AppSavedChip(
    label: label,
    duration: '',
    semanticLabel: label,
    selected: selected,
    onTap: onTap,
  );
}
