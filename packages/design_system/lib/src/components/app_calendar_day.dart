import 'package:flutter/widgets.dart';

import '../tokens/app_radii.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_pressable.dart';

/// Un día del calendario (`Agenda/Day/*`): círculo de 48. Hoy lleva borde
/// ámbar; el elegido, ámbar lleno. Sin [onTap] es un día pasado: atenuado y
/// sin acción.
class AppCalendarDay extends StatelessWidget {
  const AppCalendarDay({
    super.key,
    required this.day,
    required this.semanticLabel,
    required this.onTap,
    this.isToday = false,
    this.selected = false,
  });

  /// Número del día.
  final int day;

  /// Fecha completa para el lector («Viernes 20 de noviembre»).
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool isToday;
  final bool selected;

  static const double size = 48;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final VoidCallback? tap = onTap;
    final bool isPast = tap == null && !selected;
    final Color color = switch ((selected, isPast, isToday)) {
      (true, _, _) => theme.textOnBrand,
      (_, true, _) => theme.textTertiary,
      (_, _, true) => theme.textBrand,
      _ => theme.textPrimary,
    };
    final Widget label = SizedBox.square(
      dimension: size,
      child: Center(
        child: Text(
          '$day',
          style: (isPast ? AppTypography.bodyLarge : AppTypography.labelLarge)
              .copyWith(color: color),
        ),
      ),
    );
    if (isPast) {
      return Semantics(
        label: semanticLabel,
        enabled: false,
        excludeSemantics: true,
        child: label,
      );
    }
    return AppPressable(
      onTap: tap,
      color: selected ? theme.actionPrimaryDefault : null,
      pressedColor: selected
          ? theme.actionPrimaryPressed
          : theme.bgSurfacePressed,
      borderColor: isToday && !selected ? theme.borderBrand : null,
      borderRadius: BorderRadius.circular(AppRadii.full),
      semanticLabel: semanticLabel,
      selected: selected,
      child: label,
    );
  }
}
