import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../i18n/strings.g.dart';
import '../common/photo_frame_header.dart';

/// Elegir un valor de los ajustes de las fotos (intervalo u orden): una ficha
/// por opción, centradas como en el apagado de Sonidos (04.3). La elegida va
/// marcada y cada toque se guarda al momento.
///
/// Penpot no tiene esta pantalla; sigue la de 04.3.
class PhotoChoiceScreen<T> extends StatelessWidget {
  const PhotoChoiceScreen({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    required this.onBack,
  });

  final String title;
  final List<T> options;
  final T selected;
  final String Function(T option) labelOf;
  final ValueChanged<T> onSelected;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PhotoFrameHeader(title: title, backLabel: photosStrings.photos.back, onBack: onBack),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s800, AppLayout.margin, AppSpacing.s800),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.s400,
                    runSpacing: AppSpacing.s400,
                    children: <Widget>[
                      for (final T option in options)
                        AppSavedChip(
                          label: labelOf(option),
                          duration: '',
                          selected: option == selected,
                          semanticLabel: labelOf(option),
                          onTap: () => onSelected(option),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
