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
///
/// Solo se cierra cuando está delante: si «Ver ajustes» abrió otra pantalla
/// encima, se cierra al volver a ella (cerrarse antes quitaría la de encima).
class BatteryCriticalScreen extends StatefulWidget {
  const BatteryCriticalScreen({
    super.key,
    required this.wallClock,
    required this.onOpenSettings,
    required this.onClose,
  });

  final WallClock wallClock;
  final VoidCallback onOpenSettings;
  final VoidCallback onClose;

  @override
  State<BatteryCriticalScreen> createState() => _BatteryCriticalScreenState();
}

class _BatteryCriticalScreenState extends State<BatteryCriticalScreen> {
  /// Ya pidió cerrarse: no lo pide dos veces.
  bool _closing = false;

  static BatteryWarning? _pending(BatteryGuardSnapshot snapshot) {
    final BatteryWarning? critical = snapshot.warning(
      BatteryWarningKind.critical,
    );
    return critical == null || critical.acknowledged ? null : critical;
  }

  /// Sin crítica pendiente y delante: se cierra tras este fotograma.
  void _closeWhenInFront(BuildContext context) {
    final bool inFront = ModalRoute.of(context)?.isCurrent ?? true;
    if (_closing || !inFront) {
      return;
    }
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) {
        widget.onClose();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final BatteryTranslations$battery$critical$es criticalStrings =
        batteryStrings.battery.critical;
    final bool night = AppToneScope.of(context) == AppTone.night;
    return BlocBuilder<BatteryGuardCubit, BatteryGuardSnapshot>(
      builder: (BuildContext context, BatteryGuardSnapshot snapshot) {
        final BatteryWarning? critical = _pending(snapshot);
        if (critical == null) {
          _closeWhenInFront(context);
          return const Scaffold(body: SizedBox.shrink());
        }
        final DateTime? alarmAt = snapshot.nextAlarm?.ringsAt;
        return Scaffold(
          body: AppFullScreenAlert(
            icon: AppIcons.batteryAlert,
            title: criticalStrings.title(
              level: BatteryFormat.percent(critical.level),
            ),
            subtitle: BatteryFormat.criticalMessage(
              level: critical.level,
              alarmTime: alarmAt == null
                  ? null
                  : BatteryFormat.clock(alarmAt, widget.wallClock),
            ),
            variant: night
                ? AppFullScreenVariant.night
                : AppFullScreenVariant.danger,
            secondary: AppAlertAction(
              label: criticalStrings.settings,
              icon: AppIcons.settings,
              onPressed: widget.onOpenSettings,
            ),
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
