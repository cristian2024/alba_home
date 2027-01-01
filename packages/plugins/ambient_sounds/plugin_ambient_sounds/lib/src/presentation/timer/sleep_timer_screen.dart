import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/ambient_sounds_service.dart';
import '../../i18n/strings.g.dart';
import '../common/ambient_sounds_cubit.dart';
import '../common/sound_look.dart';
import '../common/sounds_format.dart';

/// Medidas del apagado automático que no son tokens (04.3).
abstract final class SleepTimerLayout {
  /// Ancho de cada columna de opciones: las tres quedan centradas.
  static const double columnWidth = 166;

  /// Opciones por fila.
  static const int perRow = 3;
}

/// Apagar el sonido (04.3): seis opciones y cuándo se apagará. Cada opción se
/// guarda al momento.
class SleepTimerScreen extends StatelessWidget {
  const SleepTimerScreen({
    super.key,
    required this.wallClock,
    required this.onBack,
  });

  final WallClock wallClock;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$timer$es timerStrings =
        soundsStrings.sounds.timer;
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle bodyStyle = AppTypography.body.copyWith(
      color: theme.textSecondary,
    );
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<AmbientSoundsCubit, AmbientSoundsSnapshot>(
          builder: (BuildContext context, AmbientSoundsSnapshot snapshot) {
            final SleepTimerOption selected = snapshot.preferences.timer;
            final String? soundId =
                snapshot.session.soundId ?? snapshot.preferences.lastSoundId;
            final AmbientSoundsCubit cubit = context.read<AmbientSoundsCubit>();
            const List<SleepTimerOption> options = SleepTimerOption.values;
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
                        semanticLabel: timerStrings.back,
                        variant: AppButtonVariant.ghost,
                        onPressed: onBack,
                      ),
                      const SizedBox(width: AppSpacing.s200),
                      Flexible(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: AppSpacing.s400,
                          children: <Widget>[
                            Semantics(
                              header: true,
                              child: Text(
                                timerStrings.title,
                                style: AppTypography.title.copyWith(
                                  color: theme.textPrimary,
                                ),
                              ),
                            ),
                            if (soundId != null)
                              Flexible(
                                child: Text(
                                  SoundLook.name(soundId),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: bodyStyle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppLayout.margin,
                      AppSpacing.s800,
                      AppLayout.margin,
                      AppSpacing.s800,
                    ),
                    child: Column(
                      spacing: AppSpacing.s400,
                      children: <Widget>[
                        for (
                          int start = 0;
                          start < options.length;
                          start += SleepTimerLayout.perRow
                        )
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              for (final SleepTimerOption option
                                  in options
                                      .skip(start)
                                      .take(SleepTimerLayout.perRow))
                                SizedBox(
                                  width: SleepTimerLayout.columnWidth,
                                  child: Center(
                                    child: AppSavedChip(
                                      label: SoundsFormat.option(option),
                                      duration: '',
                                      selected: option == selected,
                                      semanticLabel: SoundsFormat.option(
                                        option,
                                      ),
                                      onTap: () => cubit.setTimer(option),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        // Con las separaciones de la columna, 36 bajo las opciones (y 300).
                        const SizedBox(height: AppSpacing.s100),
                        _TimerSummary(
                          snapshot: snapshot,
                          wallClock: wallClock,
                          style: AppTypography.bodyLarge.copyWith(
                            color: theme.textSecondary,
                          ),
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

/// «Se apagará a las 23:45.» y la bajada del último minuto, o «Sonará hasta
/// que lo pares.».
class _TimerSummary extends StatelessWidget {
  const _TimerSummary({
    required this.snapshot,
    required this.wallClock,
    required this.style,
  });

  final AmbientSoundsSnapshot snapshot;
  final WallClock wallClock;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$timer$es timerStrings =
        soundsStrings.sounds.timer;
    final SoundSession session = snapshot.session;
    final DateTime? endsAt = session.isPlaying
        ? session.endsAt
        : SleepTimer.endsAt(snapshot.preferences.timer, snapshot.now);
    return Text(
      endsAt == null
          ? timerStrings.forever
          : '${timerStrings.endsAt(time: SoundsFormat.clock(endsAt, wallClock))}\n${timerStrings.fade}',
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
