import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:time_format/time_format.dart';

import '../i18n/strings.g.dart';
import 'time_format_sample.dart';

/// Elegir el formato de hora (11.1, 11.2): una ficha por formato, con la misma
/// hora escrita a su manera, y la nota de dónde cambia.
class TimeFormatScreen extends StatelessWidget {
  const TimeFormatScreen({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onBack,
  });

  final TimeFormat selected;
  final ValueChanged<TimeFormat> onSelected;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final TimeFormatTranslations$timeFormat$es strings =
        timeFormatStrings.timeFormat;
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
                    child: Text(
                      strings.title,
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
                  AppSpacing.s600,
                  AppLayout.margin,
                  AppSpacing.s800,
                ),
                child: Column(
                  spacing: AppSpacing.s800,
                  children: <Widget>[
                    Row(
                      spacing: AppSpacing.s400,
                      children: <Widget>[
                        for (final TimeFormat format in TimeFormat.values)
                          Expanded(
                            child: _FormatCard(
                              format: format,
                              isSelected: format == selected,
                              onTap: () => onSelected(format),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      strings.note,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLarge.copyWith(
                        color: theme.textSecondary,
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

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.format,
    required this.isSelected,
    required this.onTap,
  });

  final TimeFormat format;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TimeFormatTranslations$timeFormat$es strings =
        timeFormatStrings.timeFormat;
    final TimeText sample = TimeFormatter(
      format: format,
      am: strings.am,
      pm: strings.pm,
    ).time(TimeFormatSample.hour, TimeFormatSample.minute);
    return AppTimeFormatCard(
      sample: sample.digits,
      samplePeriod: sample.period,
      label: switch (format) {
        TimeFormat.hours24 => strings.hours24,
        TimeFormat.hours12 => strings.hours12,
      },
      selected: isSelected,
      onTap: onTap,
    );
  }
}
