import 'package:agenda_domain/agenda_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/agenda_choice_chip.dart';
import '../common/agenda_header.dart';

/// Nombre de algo de la agenda (10.4), el único sitio con teclado. Campo con el
/// foco y sugerencias en fichas debajo. En horizontal el teclado del sistema
/// tapa casi toda la pantalla, así que mientras está abierto el campo sube a
/// la cabecera, en lugar del título, y las sugerencias se ocultan.
class AgendaNameScreen extends StatefulWidget {
  const AgendaNameScreen({
    super.key,
    required this.kind,
    required this.initialName,
    required this.onDone,
  });

  /// Las sugerencias no son las mismas para un recordatorio que para un evento.
  final AgendaKind kind;
  final String initialName;

  /// Con el nombre escrito («Listo») o `null` al cerrar sin cambios.
  final ValueChanged<String?> onDone;

  @override
  State<AgendaNameScreen> createState() => _AgendaNameScreenState();
}

class _AgendaNameScreenState extends State<AgendaNameScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  )..selection = TextSelection.collapsed(offset: widget.initialName.length);

  /// El mismo campo pasa de debajo de la cabecera a la cabecera sin perder
  /// el foco ni el teclado.
  final GlobalKey _fieldKey = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> get _suggestions {
    final AgendaTranslations$agenda$nameScreen$reminders$es reminders =
        agendaStrings.agenda.nameScreen.reminders;
    final AgendaTranslations$agenda$nameScreen$events$es events =
        agendaStrings.agenda.nameScreen.events;
    return widget.kind == AgendaKind.reminder
        ? <String>[
            reminders.first,
            reminders.second,
            reminders.third,
            reminders.fourth,
          ]
        : <String>[events.first, events.second, events.third, events.fourth];
  }

  void _suggest(String name) => _controller.value = TextEditingValue(
    text: name,
    selection: TextSelection.collapsed(offset: name.length),
  );

  void _done() => widget.onDone(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final AgendaTranslations$agenda$nameScreen$es screenStrings =
        agendaStrings.agenda.nameScreen;
    final bool keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final Widget field = _NameField(
      key: _fieldKey,
      controller: _controller,
      semanticLabel: screenStrings.field,
      onSubmitted: _done,
    );
    return Scaffold(
      // El teclado no encoge la pantalla: con él abierto, todo está en la
      // cabecera.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AgendaHeader(
              title: screenStrings.title,
              leading: AppIcons.x,
              leadingLabel: screenStrings.close,
              top: AppSpacing.s100,
              onLeading: () => widget.onDone(null),
              action: AppButton(
                label: screenStrings.done,
                icon: AppIcons.check,
                onPressed: _done,
              ),
              content: keyboardOpen ? field : null,
            ),
            if (!keyboardOpen) ...<Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s800,
                  AppSpacing.s300,
                  AppSpacing.s800,
                  0,
                ),
                child: field,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s800,
                  AppSpacing.s200,
                  AppSpacing.s800,
                  0,
                ),
                child: Wrap(
                  spacing: AppSpacing.s300,
                  runSpacing: AppSpacing.s300,
                  children: <Widget>[
                    for (final String name in _suggestions)
                      AgendaChoiceChip(
                        label: name,
                        onTap: () => _suggest(name),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// El campo del nombre: superficie con borde ámbar y cursor ámbar.
class _NameField extends StatelessWidget {
  const _NameField({
    super.key,
    required this.controller,
    required this.semanticLabel,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String semanticLabel;
  final VoidCallback onSubmitted;

  static const double height = 56;
  static const double horizontalPadding = 19;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: theme.bgSurfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.large),
        border: Border.all(
          color: theme.borderFocus,
          width: AppSizes.strokeThin,
        ),
      ),
      child: Semantics(
        label: semanticLabel,
        textField: true,
        child: TextField(
          controller: controller,
          autofocus: true,
          maxLength: AgendaItem.maxNameLength,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (String _) => onSubmitted(),
          cursorColor: theme.borderFocus,
          style: AppTypography.bodyLarge.copyWith(color: theme.textPrimary),
          decoration: const InputDecoration.collapsed(
            hintText: '',
          ).copyWith(counterText: ''),
        ),
      ),
    );
  }
}
