/// Los límites y ritmos del reloj.
abstract final class ClockLimits {
  /// Los bloques que caben a la vez, uno a cada lado de la hora.
  static const int maxBlocks = 2;

  /// Cada cuánto se comprueba si ha cambiado la fase de la noche.
  static const Duration refreshEvery = Duration(seconds: 20);

  /// Lo que se suma a cada luminancia en el contraste de WCAG.
  static const double wcagFlare = 0.05;

  /// Valor máximo de un canal de color de 8 bits.
  static const int maxChannel = 255;

  /// Bytes de un píxel RGBA.
  static const int bytesPerPixel = 4;
}
