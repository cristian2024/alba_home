import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens/app_layout.dart';

/// Ajusta Alba al espacio útil de cada pantalla.
///
/// El diseño es de 891 × 411 dp. Un teléfono con su densidad de fábrica da
/// menos (el Mate 20 Lite, unos 750 × 330 con la barra de estado y la
/// cámara), y con las medidas de Penpot todo se ve grande y no cabe. Este
/// widget encoge todo lo de debajo —textos, botones, diálogos, teclado— con
/// un solo factor, [factorFor]: el que hace caber el alto o el ancho del
/// diseño, sin bajar de [minFactor]. Las pantallas ven el espacio que queda
/// en dp de diseño y se adaptan a él (desplazamiento, posiciones desde abajo).
///
/// Va justo dentro de `MaterialApp.builder`, para que el `Navigator` y sus
/// diálogos queden dentro.
class AppViewport extends StatelessWidget {
  const AppViewport({super.key, required this.child});

  final Widget child;

  /// El mínimo: 420/480, la densidad para la que está pensado el diseño en
  /// el Mate 20 Lite frente a la de fábrica. Más pequeño, los toques de 48
  /// quedarían demasiado chicos.
  static const double minFactor = 0.875;

  /// El factor para un espacio útil de [size] dp.
  static double factorFor(Size size) => math.min(
    1,
    math.max(
      minFactor,
      math.min(
        size.width / AppLayout.screenWidth,
        size.height / AppLayout.screenHeight,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final EdgeInsets padding = media.padding;
    final Size usable = Size(
      media.size.width - padding.horizontal,
      media.size.height - padding.vertical,
    );
    final double factor = factorFor(usable);
    if (factor == 1) {
      return child;
    }
    final Size logical = media.size / factor;
    return MediaQuery(
      data: media.copyWith(
        size: logical,
        padding: padding / factor,
        viewPadding: media.viewPadding / factor,
        viewInsets: media.viewInsets / factor,
        systemGestureInsets: media.systemGestureInsets / factor,
        devicePixelRatio: media.devicePixelRatio * factor,
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: logical.width,
          maxWidth: logical.width,
          minHeight: logical.height,
          maxHeight: logical.height,
          child: Transform.scale(
            scale: factor,
            alignment: Alignment.topLeft,
            child: child,
          ),
        ),
      ),
    );
  }
}
