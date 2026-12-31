import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/agenda_format.dart';

/// A qué parte de una serie se aplica un cambio.
enum SeriesScope { onlyDay, all }

/// Las preguntas a pantalla completa de la edición.
abstract final class AgendaQuestions {
  /// 10.9 o, para borrar, 10.9b. `null` si se cierra sin elegir.
  static Future<SeriesScope?> askScope(
    BuildContext context, {
    required AgendaItem item,
    required DateTime day,
    required bool isDeleting,
  }) {
    final AgendaTranslations$agenda$series$es seriesStrings =
        agendaStrings.agenda.series;
    return _push<SeriesScope>(
      context,
      (BuildContext context) => _QuestionScreen(
        closeLabel: seriesStrings.close,
        alert: AppFullScreenAlert(
          icon: isDeleting ? AppIcons.trash : AppIcons.pencil,
          variant: isDeleting
              ? AppFullScreenVariant.danger
              : AppFullScreenVariant.normal,
          title: isDeleting
              ? seriesStrings.deleteTitle
              : seriesStrings.changeTitle,
          subtitle: seriesStrings.body(
            name: item.name,
            when: AgendaFormat.repeatInSentence(item.repeat),
          ),
          secondary: AppAlertAction(
            label: seriesStrings.all,
            icon: AppIcons.repeat,
            onPressed: () => Navigator.of(context).pop(SeriesScope.all),
          ),
          primary: AppAlertAction(
            label: seriesStrings.only(day: AgendaFormat.weekdayDay(day)),
            icon: AppIcons.calendar,
            onPressed: () => Navigator.of(context).pop(SeriesScope.onlyDay),
          ),
        ),
      ),
    );
  }

  /// «¿Descartar los cambios?», como en las alarmas (03.3b). [name] es `null`
  /// si aún no está guardado.
  static Future<bool> confirmDiscard(
    BuildContext context, {
    String? name,
  }) async {
    final AgendaTranslations$agenda$discard$es discardStrings =
        agendaStrings.agenda.discard;
    final bool? discard = await _push<bool>(
      context,
      (BuildContext context) => Scaffold(
        body: AppFullScreenAlert(
          icon: AppIcons.pencil,
          title: discardStrings.title,
          subtitle: name == null
              ? discardStrings.bodyNew
              : discardStrings.bodyEdit(name: name),
          secondary: AppAlertAction(
            label: discardStrings.discard,
            icon: AppIcons.x,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          primary: AppAlertAction(
            label: discardStrings.keep,
            icon: AppIcons.pencil,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ),
      ),
    );
    return discard ?? false;
  }

  static Future<T?> _push<T>(BuildContext context, WidgetBuilder builder) =>
      Navigator.of(
        context,
      ).push<T>(MaterialPageRoute<T>(fullscreenDialog: true, builder: builder));
}

/// Una pregunta con × arriba para volver sin elegir.
class _QuestionScreen extends StatelessWidget {
  const _QuestionScreen({required this.alert, required this.closeLabel});

  final AppFullScreenAlert alert;
  final String closeLabel;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: alert),
          Positioned(
            left: AppSpacing.s200,
            top: 0,
            child: AppIconButton(
              icon: AppIcons.x,
              semanticLabel: closeLabel,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
