import 'package:flutter/widgets.dart';

import '../tokens/app_icon_data.dart';
import '../tokens/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_theme_colors.dart';
import '../tokens/app_typography.dart';
import 'app_button.dart';
import 'app_full_screen_alert.dart';
import 'app_icon.dart';
import 'app_pressable.dart';

/// Aspecto de una fila de la agenda (`Agenda/Row/*`).
enum AppAgendaRowVariant {
  /// Lo que viene.
  normal,

  /// Un recordatorio sin hacer: lavado ocre con borde.
  pending,

  /// Recién hecho o borrado, mientras se puede deshacer: hundida.
  done,
}

/// Fila de la agenda (`Agenda/Row/*`), de 72 de alto y radio 16: hora, icono,
/// nombre y detalle. Con [action], un botón de 48 a la derecha («Hecho»); sin
/// él, un *chevron*. Tocar la fila la abre; el botón es un control aparte
/// para el lector.
class AppAgendaRow extends StatelessWidget {
  const AppAgendaRow({
    super.key,
    required this.time,
    required this.icon,
    required this.name,
    required this.detail,
    required this.onTap,
    this.variant = AppAgendaRowVariant.normal,
    this.isAllDay = false,
    this.action,
    this.semanticLabel,
    this.period,
  });

  /// Hora ya formateada («09:00») o, con [isAllDay], «Todo el día».
  final String time;

  /// «a. m.» o «p. m.», debajo de la hora, si es de 12 horas.
  final String? period;
  final bool isAllDay;
  final AppIconData icon;
  final String name;

  /// «Hasta las 16:00 · avisa 1 h antes».
  final String detail;
  final AppAgendaRowVariant variant;

  /// Sin él la fila no se pulsa, pero no se atenúa: la de «Deshacer».
  final VoidCallback? onTap;
  final AppAlertAction? action;
  final String? semanticLabel;

  static const double height = 72;
  static const double _timeWidth = 96;

  /// Hueco del botón, que va encima como control aparte.
  static const double _actionWidth = 152;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color secondaryColor = theme.textSecondary;
    final (
      Color background,
      Color border,
      Color timeColor,
      Color nameColor,
      Color detailColor,
    ) = switch (variant) {
      AppAgendaRowVariant.normal => (
        theme.bgSurfaceRaised,
        theme.borderDefault,
        theme.textPrimary,
        theme.textPrimary,
        secondaryColor,
      ),
      AppAgendaRowVariant.pending => (
        theme.bgWarningSubtle,
        theme.borderWarning,
        theme.textWarning,
        theme.textPrimary,
        theme.textWarning,
      ),
      AppAgendaRowVariant.done => (
        theme.bgSurfaceSunken,
        theme.borderDefault,
        secondaryColor,
        secondaryColor,
        secondaryColor,
      ),
    };
    final BorderRadius radius = BorderRadius.circular(AppRadii.large);
    final VoidCallback? tap = onTap;
    final AppAlertAction? button = action;
    final String? periodText = period;
    final String label =
        semanticLabel ??
        <String>[
          <String>[time, ?periodText].join(' '),
          name,
          detail,
        ].join(', ');
    final Widget content = SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.s600),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: _timeWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    time,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (isAllDay ? AppTypography.label : AppTypography.title)
                            .copyWith(color: timeColor),
                  ),
                  if (periodText != null)
                    Text(
                      periodText,
                      maxLines: 1,
                      style: AppTypography.label.copyWith(color: detailColor),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s300),
            AppIcon(icon, color: detailColor),
            const SizedBox(width: AppSpacing.s500),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(color: nameColor),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(color: detailColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s400),
            if (button != null)
              const SizedBox(width: _actionWidth + AppSpacing.s300)
            else if (tap != null)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.s600),
                child: AppIcon(
                  AppIcons.chevronRight,
                  color: theme.textTertiary,
                ),
              ),
          ],
        ),
      ),
    );
    return Stack(
      children: <Widget>[
        if (tap == null)
          Semantics(
            container: true,
            label: label,
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                borderRadius: radius,
                border: Border.all(color: border),
              ),
              child: content,
            ),
          )
        else
          AppPressable(
            onTap: tap,
            color: background,
            pressedColor: theme.bgSurfacePressed,
            borderColor: border,
            borderRadius: radius,
            semanticLabel: label,
            child: content,
          ),
        if (button != null)
          Positioned(
            right: AppSpacing.s300,
            top: (height - AppSizes.controlMedium) / 2,
            // Nodo propio: sin él, el lector lo funde con toda la fila.
            child: Semantics(
              container: true,
              child: AppButton(
                label: button.label,
                icon: button.icon,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.standard,
                semanticLabel: button.semanticLabel,
                onPressed: button.onPressed,
              ),
            ),
          ),
      ],
    );
  }
}
