import 'package:design_system/design_system.dart';

/// Medidas de la cocina que no son de un solo widget.
abstract final class KitchenLayout {
  /// Lo que se deja libre abajo en las pantallas del modo (05.1, 05.2 y
  /// 05.2b): ahí pinta la app los puntos del selector de modos, a 16 del
  /// borde.
  static const double modeDotsClearance = AppSpacing.s1000;
}
