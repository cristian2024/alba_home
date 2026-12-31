import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/agenda_choice_chip.dart';
import '../common/agenda_format.dart';
import 'agenda_picker_scaffold.dart';

/// Cuándo avisar de un evento (10.8). [sentenceFor] dice cuándo avisaría con
/// cada opción.
class AgendaAlertChoiceScreen extends StatefulWidget {
  const AgendaAlertChoiceScreen({
    super.key,
    required this.initial,
    required this.isAllDay,
    required this.sentenceFor,
  });

  final AgendaAlert initial;

  /// Los de día entero solo avisan a las 9:00, de ese día o del anterior.
  final bool isAllDay;
  final String Function(AgendaAlert alert) sentenceFor;

  @override
  State<AgendaAlertChoiceScreen> createState() =>
      _AgendaAlertChoiceScreenState();
}

class _AgendaAlertChoiceScreenState extends State<AgendaAlertChoiceScreen> {
  late AgendaAlert _alert = widget.initial;

  static const List<AgendaAlert> _allDayOptions = <AgendaAlert>[
    AgendaAlert.none,
    AgendaAlert.atStart,
    AgendaAlert.oneDay,
  ];

  /// Opciones por fila.
  static const int _perRow = 3;

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$alertScreen$es alertStrings =
        agendaStrings.agenda.alertScreen;
    final List<AgendaAlert> options = widget.isAllDay
        ? _allDayOptions
        : AgendaAlert.values;
    return AgendaPickerScaffold(
      title: alertStrings.title,
      backLabel: alertStrings.back,
      onBack: () => Navigator.of(context).pop(_alert),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s800),
        child: Column(
          children: <Widget>[
            for (
              int row = 0;
              row * _perRow < options.length;
              row++
            ) ...<Widget>[
              if (row > 0) const SizedBox(height: AppSpacing.s400),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s400,
                runSpacing: AppSpacing.s400,
                children: <Widget>[
                  for (final AgendaAlert alert
                      in options.skip(row * _perRow).take(_perRow))
                    AgendaChoiceChip(
                      label: AgendaFormat.alert(
                        alert,
                        isAllDay: widget.isAllDay,
                      ),
                      selected: alert == _alert,
                      onTap: () => setState(() => _alert = alert),
                    ),
                ],
              ),
            ],
            const SizedBox(height: _sentenceGap),
            Semantics(
              liveRegion: true,
              child: Text(
                alertStrings.sentence(text: widget.sentenceFor(_alert)),
                textAlign: TextAlign.center,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppThemeColors.of(context).textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const double _sentenceGap = 36;
}
