import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/kitchen_format.dart';
import '../common/kitchen_header.dart';

/// Nombre del temporizador (05.4): el único sitio con teclado. Campo con el
/// foco y sugerencias en fichas debajo; el teclado del sistema ocupa la parte
/// de abajo.
class TimerNameScreen extends StatefulWidget {
  const TimerNameScreen({super.key, required this.initialName, required this.onDone});

  final String initialName;

  /// Con el nombre escrito («Listo») o `null` al cerrar sin cambios.
  final ValueChanged<String?> onDone;

  /// Lo más largo que cabe en una tarjeta.
  static const int maxLength = 24;

  @override
  State<TimerNameScreen> createState() => _TimerNameScreenState();
}

class _TimerNameScreenState extends State<TimerNameScreen> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName)
    ..selection = TextSelection.collapsed(offset: widget.initialName.length);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _suggest(String name) => _controller.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );

  void _done() => widget.onDone(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final KitchenTranslations$kitchen$nameScreen$es screenStrings = kitchenStrings.kitchen.nameScreen;
    final AppThemeColors theme = AppThemeColors.of(context);
    return Scaffold(
      // El teclado tapa la parte de abajo, que está vacía: nada se mueve.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            KitchenHeader(
              title: screenStrings.title,
              closeLabel: screenStrings.close,
              onClose: () => widget.onDone(null),
              action: AppButton(label: screenStrings.done, icon: AppIcons.check, onPressed: _done),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s800, AppSpacing.s300, AppSpacing.s800, 0),
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 19),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: theme.bgSurfaceRaised,
                  borderRadius: BorderRadius.circular(AppRadii.large),
                  border: Border.all(color: theme.borderFocus, width: AppSizes.strokeThin),
                ),
                child: Semantics(
                  label: screenStrings.field,
                  textField: true,
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    maxLength: TimerNameScreen.maxLength,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (String _) => _done(),
                    cursorColor: theme.borderFocus,
                    style: AppTypography.bodyLarge.copyWith(color: theme.textPrimary),
                    decoration: const InputDecoration.collapsed(hintText: '').copyWith(counterText: ''),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s800, AppSpacing.s200, AppSpacing.s800, 0),
              child: Wrap(
                spacing: AppSpacing.s300,
                runSpacing: AppSpacing.s300,
                children: <Widget>[
                  for (final String name in KitchenFormat.nameSuggestions)
                    AppSavedChip(label: name, duration: '', onTap: () => _suggest(name)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
