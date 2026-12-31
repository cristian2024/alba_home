import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../i18n/strings.g.dart';
import 'language_names.dart';

/// Elegir el idioma (08.4): una ficha por idioma, centradas, con el elegido
/// marcado, y la nota de que cambia al momento.
///
/// Penpot muestra seis idiomas; aquí salen solo los que Alba tiene
/// traducidos ([languages]).
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({
    super.key,
    required this.languages,
    required this.selected,
    required this.onSelected,
    required this.onBack,
  });

  final List<String> languages;
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final LanguageTranslations$language$es strings = languageStrings.language;
    final AppThemeColors theme = AppThemeColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: AppSizes.controlLarge,
              child: Row(
                children: <Widget>[
                  const SizedBox(width: AppSpacing.s200),
                  AppIconButton(
                    icon: AppIcons.chevronLeft,
                    semanticLabel: strings.back,
                    variant: AppButtonVariant.ghost,
                    onPressed: onBack,
                  ),
                  const SizedBox(width: AppSpacing.s200),
                  Semantics(
                    header: true,
                    child: Text(strings.title, style: AppTypography.title.copyWith(color: theme.textPrimary)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s800, AppLayout.margin, AppSpacing.s800),
                child: Column(
                  spacing: AppSpacing.s1000,
                  children: <Widget>[
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.s1000,
                      runSpacing: AppSpacing.s400,
                      children: <Widget>[
                        for (final String code in languages)
                          AppSavedChip(
                            label: LanguageNames.of(code),
                            duration: '',
                            selected: code == selected,
                            semanticLabel: LanguageNames.of(code),
                            onTap: () => onSelected(code),
                          ),
                      ],
                    ),
                    Text(
                      strings.note,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLarge.copyWith(color: theme.textSecondary),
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
}
