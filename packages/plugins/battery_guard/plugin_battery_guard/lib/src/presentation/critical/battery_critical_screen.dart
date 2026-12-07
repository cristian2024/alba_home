import 'package:battery_guard_domain/battery_guard_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/battery_guard_service.dart';
import '../../i18n/strings.g.dart';
import '../common/battery_format.dart';
import '../common/battery_guard_cubit.dart';

/// Batería crítica (07.3 y 07.3n): conectar el cargador o la alarma no
/// sonará. Se cierra sola al aceptarla o al enchufar.
class BatteryCriticalScreen extends StatelessWidget {
  const BatteryCriticalScreen({
    super.key,
    required this.wallClock,
    required this.onOpenSettings,
    required this.onClose,
  });

  final WallClock wallClock;
  final VoidCallback onOpenSettings;
  final VoidCallback onClose;

  static BatteryWarning? _pending(BatteryGuardSnapshot snapshot) {
    final BatteryWarning? critical = snapshot.warning(BatteryWarningKind.critical);
    return critical == null || critical.acknowledged ? null : critical;
  }

  @override
  Widget build(BuildContext context) {
    final BatteryTranslations$battery$critical$es criticalStrings = batteryStrings.battery.critical;
    final bool night = AppToneScope.of(context) == AppTone.night;
    return BlocConsumer<BatteryGuardCubit, BatteryGuardSnapshot>(
      listenWhen: (BatteryGuardSnapshot previous, BatteryGuardSnapshot current) =>
          _pending(previous) != null && _pending(current) == null,
      listener: (BuildContext context, BatteryGuardSnapshot snapshot) => onClose(),
      builder: (BuildContext context, BatteryGuardSnapshot snapshot) {
        final BatteryWarning? critical = _pending(snapshot);
        if (critical == null) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final DateTime? alarmAt = snapshot.nextAlarm?.ringsAt;
        return Scaffold(
          body: AppFullScreenAlert(
            icon: AppIcons.batteryAlert,
            title: criticalStrings.title(level: BatteryFormat.percent(critical.level)),
            subtitle: BatteryFormat.criticalMessage(
              level: critical.level,
              alarmTime: alarmAt == null ? null : BatteryFormat.time(alarmAt, wallClock),
            ),
            variant: night ? AppFullScreenVariant.night : AppFullScreenVariant.danger,
            secondary: AppAlertAction(label: criticalStrings.settings, icon: AppIcons.settings, onPressed: onOpenSettings),
            primary: AppAlertAction(
              label: batteryStrings.battery.understood,
              icon: AppIcons.check,
              onPressed: context.read<BatteryGuardCubit>().acknowledgeCritical,
            ),
          ),
        );
      },
    );
  }
}
