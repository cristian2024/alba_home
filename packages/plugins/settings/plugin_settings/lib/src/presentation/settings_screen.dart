import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../i18n/strings.g.dart';
import '../settings_link.dart';

/// El índice de los ajustes (08.1): cerrar, el título y las secciones en dos
/// columnas. Cada fila abre la pantalla de su sección.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.links, required this.onOpen, required this.onClose});

  final List<SettingsLink> links;
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final SettingsTranslations$settings$es settingStrings = settingsStrings.settings;
    final AppThemeColors theme = AppThemeColors.of(context);
    final List<SettingsLink> ordered = List<SettingsLink>.of(links)
      ..sort((SettingsLink a, SettingsLink b) => a.section.index.compareTo(b.section.index));
    final int leftCount = (ordered.length + 1) ~/ 2;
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
                    icon: AppIcons.x,
                    semanticLabel: settingStrings.close,
                    variant: AppButtonVariant.ghost,
                    onPressed: onClose,
                  ),
                  const SizedBox(width: AppSpacing.s200),
                  Semantics(
                    header: true,
                    child: Text(settingStrings.title, style: AppTypography.title.copyWith(color: theme.textPrimary)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s400, AppLayout.margin, AppSpacing.s800),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppLayout.gutter,
                  children: <Widget>[
                    Expanded(child: _Column(links: ordered.take(leftCount).toList(), onOpen: onOpen)),
                    Expanded(child: _Column(links: ordered.skip(leftCount).toList(), onOpen: onOpen)),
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

/// Una columna de filas.
class _Column extends StatelessWidget {
  const _Column({required this.links, required this.onOpen});

  final List<SettingsLink> links;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s400,
        children: <Widget>[
          for (final SettingsLink link in links)
            AppSettingsRow(
              icon: link.section.icon,
              title: _title(link.section),
              onTap: () => onOpen(link.route),
            ),
        ],
      );

  static String _title(SettingsSection section) {
    final SettingsTranslations$settings$sections$es sections = settingsStrings.settings.sections;
    return switch (section) {
      SettingsSection.huawei => sections.huawei,
      SettingsSection.alarms => sections.alarms,
      SettingsSection.night => sections.night,
      SettingsSection.battery => sections.battery,
      SettingsSection.photos => sections.photos,
      SettingsSection.language => sections.language,
    };
  }
}
