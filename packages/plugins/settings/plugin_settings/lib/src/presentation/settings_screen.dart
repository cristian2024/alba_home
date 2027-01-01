import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:settings_contract/settings_contract.dart';

import '../i18n/strings.g.dart';
import '../settings_link.dart';

/// El índice de los ajustes (08.1): cerrar, el título y las secciones en dos
/// columnas, que se deslizan si no caben: la fila siguiente asoma por abajo.
/// Cada fila abre la pantalla de su sección y, si [summaryFor] da el resumen
/// de su ruta, lo muestra bajo el título.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.links,
    required this.onOpen,
    required this.onClose,
    this.summaryFor,
  });

  final List<SettingsLink> links;
  final SettingsSummaryQuery? Function(String route)? summaryFor;
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;

  static const int _columns = 2;

  /// Las filas de la columna [column]: 0, la izquierda; 1, la derecha.
  static List<SettingsLink> _column(List<SettingsLink> links, int column) =>
      <SettingsLink>[
        for (int index = column; index < links.length; index += _columns)
          links[index],
      ];

  @override
  Widget build(BuildContext context) {
    final SettingsTranslations$settings$es settingStrings =
        settingsStrings.settings;
    final AppThemeColors theme = AppThemeColors.of(context);
    final List<SettingsLink> ordered = List<SettingsLink>.of(links)
      ..sort(
        (SettingsLink a, SettingsLink b) =>
            a.section.index.compareTo(b.section.index),
      );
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
                    child: Text(
                      settingStrings.title,
                      style: AppTypography.title.copyWith(
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppLayout.margin,
                  AppSpacing.s400,
                  AppLayout.margin,
                  AppSpacing.s800,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppLayout.gutter,
                  children: <Widget>[
                    Expanded(
                      child: _Column(
                        links: _column(ordered, 0),
                        summaryFor: summaryFor,
                        onOpen: onOpen,
                      ),
                    ),
                    Expanded(
                      child: _Column(
                        links: _column(ordered, 1),
                        summaryFor: summaryFor,
                        onOpen: onOpen,
                      ),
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

/// Una columna de filas.
class _Column extends StatelessWidget {
  const _Column({
    required this.links,
    required this.summaryFor,
    required this.onOpen,
  });

  final List<SettingsLink> links;
  final SettingsSummaryQuery? Function(String route)? summaryFor;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s400,
    children: <Widget>[
      for (final SettingsLink link in links)
        _SectionRow(
          link: link,
          title: _title(link.section),
          summary: summaryFor?.call(link.route),
          onTap: () => onOpen(link.route),
        ),
    ],
  );

  static String _title(SettingsSection section) {
    final SettingsTranslations$settings$sections$es sections =
        settingsStrings.settings.sections;
    return switch (section) {
      SettingsSection.huawei => sections.huawei,
      SettingsSection.alarms => sections.alarms,
      SettingsSection.agenda => sections.agenda,
      SettingsSection.night => sections.night,
      SettingsSection.battery => sections.battery,
      SettingsSection.photos => sections.photos,
      SettingsSection.language => sections.language,
      SettingsSection.timeFormat => sections.timeFormat,
    };
  }
}

/// La fila de una sección, con su resumen si lo hay. Se suscribe al montarse:
/// al cambiar de idioma la página se monta de nuevo y el resumen llega
/// traducido.
class _SectionRow extends StatefulWidget {
  const _SectionRow({
    required this.link,
    required this.title,
    required this.summary,
    required this.onTap,
  });

  final SettingsLink link;
  final String title;
  final SettingsSummaryQuery? summary;
  final VoidCallback onTap;

  @override
  State<_SectionRow> createState() => _SectionRowState();
}

class _SectionRowState extends State<_SectionRow> {
  late final Stream<SettingsSummary>? _summary = widget.summary
      ?.watchSettingsSummary();

  @override
  Widget build(BuildContext context) => StreamBuilder<SettingsSummary>(
    stream: _summary,
    builder: (BuildContext context, AsyncSnapshot<SettingsSummary> snapshot) {
      final SettingsSummary? summary = snapshot.data;
      return AppSettingsRow(
        icon: widget.link.section.icon,
        title: widget.title,
        subtitle: summary?.text,
        attention: summary?.attention ?? false,
        onTap: widget.onTap,
      );
    },
  );
}
