import 'package:flutter/widgets.dart';

import '../theme/app_tone.dart';
import '../tokens/app_icon_data.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'app_icon.dart';
import 'app_status_colors.dart';

/// Bloque de estado (`Status/Block/*`), de 140 × 120 y sin fondo salvo si es
/// urgente: icono de 28, valor en Display y etiqueta en Label, centrados. Va a
/// los lados de la hora («6:30 · Alarma», «18 % · Batería»).
///
/// Con [maxLabelLines] 2 la etiqueta puede ser un nombre largo («Cena con los
/// primos»): si ocupa dos líneas, el bloque crece una. Alineado por abajo, su
/// última línea sigue a la altura de los demás.
class AppStatusBlock extends StatelessWidget {
  const AppStatusBlock({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.tone = AppTone.surface,
    this.urgency = AppUrgency.normal,
    this.semanticLabel,
    this.period,
    this.maxLabelLines = 1,
  });

  final AppIconData icon;
  final String value;

  /// «a. m.» o «p. m.» si [value] es una hora de 12 horas. Va junto al icono:
  /// al lado de las cifras, «12:45» no cabría en [width].
  final String? period;
  final String label;
  final AppTone tone;
  final AppUrgency urgency;

  /// Lectura completa para TalkBack; sin ella, «[label], [value]».
  final String? semanticLabel;

  /// Líneas de [label] como mucho; lo que no quepa acaba en «…».
  final int maxLabelLines;

  static const double width = 140;

  /// Con la etiqueta en una línea.
  static const double height = 120;

  static const double _topPadding = 8;
  static const double _iconSize = 28;
  static const double _iconGap = 4;
  static const double _labelGap = 2;

  /// Lo que queda debajo de la etiqueta cuando ocupa una línea.
  static double get _bottomPadding =>
      height -
      _topPadding -
      _iconSize -
      _iconGap -
      _lineHeight(AppTypography.display) -
      _labelGap -
      _lineHeight(AppTypography.label);

  static double _lineHeight(TextStyle style) => style.fontSize! * style.height!;

  @override
  Widget build(BuildContext context) {
    final String? periodText = period;
    final AppStatusColors colors = AppStatusColors.of(context, tone, urgency);
    return Semantics(
      label: semanticLabel ?? <String>['$label, $value', ?periodText].join(' '),
      excludeSemantics: true,
      child: Container(
        width: width,
        constraints: const BoxConstraints(minHeight: height),
        decoration: BoxDecoration(
          color: colors.blockBackground,
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        padding: EdgeInsets.only(top: _topPadding, bottom: _bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.s150,
              children: <Widget>[
                AppIcon(icon, size: _iconSize, color: colors.icon),
                if (periodText != null)
                  Text(
                    periodText,
                    maxLines: 1,
                    style: AppTypography.label.copyWith(
                      color: colors.secondaryText,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: _iconGap),
            Text(
              value,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: AppTypography.display.copyWith(color: colors.text),
            ),
            const SizedBox(height: _labelGap),
            Text(
              label,
              maxLines: maxLabelLines,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: colors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}
