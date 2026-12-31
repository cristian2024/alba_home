import 'package:clock_contract/clock_contract.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/painting.dart';
import '../common/clock_limits.dart';

/// Sobre qué fondo va el texto del reloj.
abstract final class ClockTone {
  /// De noche, [AppTone.night]; con foto, [AppTone.photo].
  ///
  /// Sin foto, el fondo del tema se funde a negro antes y después de la noche
  /// ([NightPhase.darkness]). Penpot solo dibuja ese fundido con foto (02.4a,
  /// 02.4b), con el texto claro: aquí el texto pasa de [AppTone.surface] a
  /// [AppTone.photo] cuando el texto del tema que peor se lee (la hora o la
  /// fecha y los bloques, en el color secundario) baja de [readable] y el claro
  /// se lee mejor. En el tema oscuro el texto ya es claro y no cambia.
  static AppTone of({
    required NightPhase phase,
    required bool hasPhoto,
    required AppThemeColors theme,
  }) {
    if (phase.isNight) {
      return AppTone.night;
    }
    if (hasPhoto) {
      return AppTone.photo;
    }
    if (phase.darkness == 0) {
      return AppTone.surface;
    }
    final Color background = backgroundAt(phase.darkness, theme);
    final double primary = contrast(theme.textPrimary, background);
    final double secondary = contrast(theme.textSecondary, background);
    final double themeText = primary < secondary ? primary : secondary;
    if (themeText >= readable) {
      return AppTone.surface;
    }
    return contrast(theme.textOnPhoto, background) > themeText
        ? AppTone.photo
        : AppTone.surface;
  }

  /// Contraste mínimo de texto normal (WCAG AA).
  static const double readable = 4.5;

  /// El fondo sin foto con [darkness] de negro encima.
  static Color backgroundAt(double darkness, AppThemeColors theme) =>
      Color.alphaBlend(
        AppNightColors.bg.withValues(alpha: darkness),
        theme.bgCanvas,
      );

  /// Contraste WCAG entre dos colores opacos, de 1 a 21.
  static double contrast(Color a, Color b) {
    final double first = a.computeLuminance();
    final double second = b.computeLuminance();
    final double lighter = first > second ? first : second;
    final double darker = first > second ? second : first;
    return (lighter + ClockLimits.wcagFlare) / (darker + ClockLimits.wcagFlare);
  }
}
