import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../i18n/strings.g.dart';

/// Medidas de 08.5.
abstract final class HuaweiGuideLayout {
  /// Ancho de la columna izquierda: el porqué, el botón y el estado.
  static const double infoWidth = 330;

  /// De la columna izquierda a los pasos.
  static const double columnGap = 38;

  /// Círculo del número de cada paso.
  static const double stepCircle = 44;

  /// Del círculo al texto de cada paso.
  static const double stepTextGap = 16;

  /// Lo que baja el texto de un paso respecto a su círculo.
  static const double stepTextTop = 10;
}

/// La guía de Huawei (08.5): por qué hace falta, el botón que abre los
/// ajustes de EMUI, el estado y los cuatro pasos.
///
/// Android no deja comprobar el ajuste, así que el estado lo marca el usuario
/// con «Ya lo hice» (y lo puede deshacer). Penpot decía que Alba lo
/// comprobaba sola.
class HuaweiGuideScreen extends StatelessWidget {
  const HuaweiGuideScreen({
    super.key,
    required this.done,
    required this.onOpenSettings,
    required this.onDoneChanged,
    required this.onBack,
  });

  final bool done;

  /// Abre los ajustes de EMUI; `false` si el teléfono no los tiene.
  final Future<bool> Function() onOpenSettings;
  final ValueChanged<bool> onDoneChanged;
  final VoidCallback onBack;

  Future<void> _openSettings(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final AppThemeColors theme = AppThemeColors.of(context);
    if (!await onOpenSettings()) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: theme.bgSurfaceRaised,
          content: Text(
            huaweiGuideStrings.huawei.unavailable,
            style: AppTypography.body.copyWith(color: theme.textPrimary),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final HuaweiGuideTranslations$huawei$es strings = huaweiGuideStrings.huawei;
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
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        strings.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(color: theme.textPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s500, AppLayout.margin, AppSpacing.s800),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: HuaweiGuideLayout.infoWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(strings.why, style: AppTypography.body.copyWith(color: theme.textSecondary)),
                          const SizedBox(height: AppSpacing.s600),
                          AppButton(
                            label: strings.openSettings,
                            icon: AppIcons.settings,
                            onPressed: () => unawaited(_openSettings(context)),
                          ),
                          const SizedBox(height: AppSpacing.s800),
                          _Status(done: done, onDoneChanged: onDoneChanged),
                        ],
                      ),
                    ),
                    const SizedBox(width: HuaweiGuideLayout.columnGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.s500,
                        children: <Widget>[
                          _Step(number: 1, text: strings.step1),
                          _Step(number: 2, text: strings.step2),
                          _Step(number: 3, text: strings.step3),
                          _Step(number: 4, text: strings.step4),
                        ],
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

/// Si la guía está hecha y el botón para cambiarlo.
class _Status extends StatelessWidget {
  const _Status({required this.done, required this.onDoneChanged});

  final bool done;
  final ValueChanged<bool> onDoneChanged;

  @override
  Widget build(BuildContext context) {
    final HuaweiGuideTranslations$huawei$es strings = huaweiGuideStrings.huawei;
    final AppThemeColors theme = AppThemeColors.of(context);
    final Color color = done ? theme.textSuccess : theme.textWarning;
    return Row(
      children: <Widget>[
        AppIcon(done ? AppIcons.check : AppIcons.info, color: color),
        const SizedBox(width: AppSpacing.s200),
        Expanded(child: Text(done ? strings.done : strings.pending, style: AppTypography.body.copyWith(color: color))),
        const SizedBox(width: AppSpacing.s400),
        AppButton(
          label: done ? strings.undo : strings.markDone,
          semanticLabel: done ? strings.undoSemantic : strings.markDoneSemantic,
          variant: done ? AppButtonVariant.ghost : AppButtonVariant.secondary,
          size: AppButtonSize.standard,
          onPressed: () => onDoneChanged(!done),
        ),
      ],
    );
  }
}

/// Un paso numerado.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    return Semantics(
      label: huaweiGuideStrings.huawei.stepSemantic(number: number, text: text),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: HuaweiGuideLayout.stepCircle,
            height: HuaweiGuideLayout.stepCircle,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: theme.bgBrandSubtle, shape: BoxShape.circle),
            child: Text('$number', style: AppTypography.labelLarge.copyWith(color: theme.textBrand)),
          ),
          const SizedBox(width: HuaweiGuideLayout.stepTextGap),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: HuaweiGuideLayout.stepTextTop),
              child: Text(text, style: AppTypography.bodyLarge.copyWith(color: theme.textPrimary)),
            ),
          ),
        ],
      ),
    );
  }
}
