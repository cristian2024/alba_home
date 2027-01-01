import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/battery_guard_service.dart';
import '../../domain/battery_threshold_steps.dart';
import '../../i18n/strings.g.dart';
import '../common/battery_format.dart';
import '../common/battery_guard_cubit.dart';

/// Avisos de batería (08.3): batería baja, carga alta y temperatura, con − y
/// +. Cada paso se guarda al momento.
class BatterySettingsScreen extends StatelessWidget {
  const BatterySettingsScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final BatteryTranslations$battery$settings$es settingsStrings =
        batteryStrings.battery.settings;
    final AppThemeColors theme = AppThemeColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<BatteryGuardCubit, BatteryGuardSnapshot>(
          buildWhen:
              (BatteryGuardSnapshot previous, BatteryGuardSnapshot current) =>
                  previous.thresholds != current.thresholds,
          builder: (BuildContext context, BatteryGuardSnapshot snapshot) {
            final BatteryThresholds thresholds = snapshot.thresholds;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: AppSizes.controlLarge,
                  child: Row(
                    children: <Widget>[
                      const SizedBox(width: AppSpacing.s200),
                      AppIconButton(
                        icon: AppIcons.chevronLeft,
                        semanticLabel: settingsStrings.back,
                        variant: AppButtonVariant.ghost,
                        onPressed: onBack,
                      ),
                      const SizedBox(width: AppSpacing.s200),
                      Semantics(
                        header: true,
                        child: Text(
                          settingsStrings.title,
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
                      AppSpacing.s800,
                      AppSpacing.s400,
                      AppSpacing.s800,
                      AppSpacing.s800,
                    ),
                    child: Column(
                      spacing: AppSpacing.s400,
                      children: <Widget>[
                        _ThresholdRow(
                          kind: BatteryThresholdKind.low,
                          thresholds: thresholds,
                          icon: AppIcons.batteryLow,
                          title: settingsStrings.low,
                          subtitle: settingsStrings.lowDetail,
                          value: BatteryFormat.percent(thresholds.low),
                        ),
                        _ThresholdRow(
                          kind: BatteryThresholdKind.high,
                          thresholds: thresholds,
                          icon: AppIcons.batteryFull,
                          title: settingsStrings.high,
                          subtitle: settingsStrings.highDetail,
                          value: BatteryFormat.percent(thresholds.high),
                        ),
                        _ThresholdRow(
                          kind: BatteryThresholdKind.temperature,
                          thresholds: thresholds,
                          icon: AppIcons.thermometer,
                          title: settingsStrings.temperature,
                          subtitle: settingsStrings.temperatureDetail,
                          value: BatteryFormat.celsius(thresholds.temperature),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Un umbral con su − y +; en el límite, el botón queda desactivado.
class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({
    required this.kind,
    required this.thresholds,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final BatteryThresholdKind kind;
  final BatteryThresholds thresholds;
  final AppIconData icon;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    final BatteryTranslations$battery$settings$es settingsStrings =
        batteryStrings.battery.settings;
    final BatteryGuardCubit cubit = context.read<BatteryGuardCubit>();
    final String name = title.toLowerCase();
    return AppSettingsRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: AppStepper(
        value: value,
        decrementLabel: settingsStrings.lower(name: name),
        incrementLabel: settingsStrings.raise(name: name),
        onDecrement: BatteryThresholdSteps.canStep(thresholds, kind, up: false)
            ? () => cubit.step(kind, up: false)
            : null,
        onIncrement: BatteryThresholdSteps.canStep(thresholds, kind, up: true)
            ? () => cubit.step(kind, up: true)
            : null,
      ),
    );
  }
}
