import 'package:ambient_sounds_domain/ambient_sounds_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wall_clock/wall_clock.dart';

import '../../domain/ambient_sound.dart';
import '../../domain/ambient_sounds_service.dart';
import '../../i18n/strings.g.dart';
import '../common/ambient_sounds_cubit.dart';
import '../common/sound_look.dart';
import '../common/sounds_format.dart';

/// Medidas de los sonidos que no son tokens (04.x).
abstract final class SoundsLayout {
  /// Ancho del botón del apagado (04.2).
  static const double timerWidth = 223;

  /// Margen derecho de la pausa (04.2).
  static const double pauseRightMargin = 24;

  /// Icono del sonido en la vista de noche (04.2n).
  static const double nightIconSize = 64;

  /// De la parte de arriba al icono de noche (04.2n).
  static const double nightTop = 72;

  /// Del nombre a los botones de noche (04.2n).
  static const double nightButtonsGap = 80;
}

/// Los sonidos: el selector (04.1), lo que suena (04.2), el fallo (04.5) y,
/// de noche, la vista sobria (04.2n) con «Cambiar sonido» para volver a la
/// cuadrícula. Tocar el sonido que suena lo pausa o lo sigue.
class SoundsScreen extends StatefulWidget {
  const SoundsScreen({
    super.key,
    required this.catalog,
    required this.wallClock,
    required this.onOpenTimer,
  });

  final List<AmbientSound> catalog;
  final WallClock wallClock;
  final VoidCallback onOpenTimer;

  @override
  State<SoundsScreen> createState() => _SoundsScreenState();
}

class _SoundsScreenState extends State<SoundsScreen> {
  /// De noche, «Cambiar sonido» muestra la cuadrícula.
  bool _choosing = false;

  void _onSound(String soundId) {
    final AmbientSoundsCubit cubit = context.read<AmbientSoundsCubit>();
    final SoundSession session = cubit.state.session;
    final bool current =
        session.soundId == soundId &&
        (session.status == SoundSessionStatus.playing ||
            session.status == SoundSessionStatus.paused);
    if (current) {
      cubit.togglePause();
    } else {
      cubit.play(soundId);
    }
    setState(() => _choosing = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppTone tone = AppToneScope.of(context);
    return Scaffold(
      backgroundColor: tone == AppTone.night ? AppNightColors.bg : null,
      body: SafeArea(
        child: BlocBuilder<AmbientSoundsCubit, AmbientSoundsSnapshot>(
          builder: (BuildContext context, AmbientSoundsSnapshot snapshot) {
            final SoundSession session = snapshot.session;
            final bool active =
                session.status == SoundSessionStatus.playing ||
                session.status == SoundSessionStatus.paused;
            if (tone == AppTone.night && active && !_choosing) {
              return _NightPlayer(
                snapshot: snapshot,
                wallClock: widget.wallClock,
                onOpenTimer: widget.onOpenTimer,
                onChange: () => setState(() => _choosing = true),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: AppSizes.controlLarge,
                  child: active
                      ? _PlayerHeader(
                          snapshot: snapshot,
                          wallClock: widget.wallClock,
                          onOpenTimer: widget.onOpenTimer,
                        )
                      : _TitleHeader(
                          tone: tone,
                          hint: session.status != SoundSessionStatus.failed,
                        ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    // Con el aviso, más arriba (04.5).
                    padding: EdgeInsets.fromLTRB(
                      0,
                      session.status == SoundSessionStatus.failed
                          ? AppSpacing.s200
                          : AppSpacing.s400,
                      0,
                      AppSpacing.s400,
                    ),
                    child: Column(
                      spacing: AppSpacing.s400,
                      children: <Widget>[
                        if (session.status == SoundSessionStatus.failed)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppLayout.margin,
                            ),
                            child: _FailedBanner(
                              soundId: session.soundId,
                              tone: tone,
                            ),
                          ),
                        _SoundGrid(
                          catalog: widget.catalog,
                          session: session,
                          tone: tone,
                          onSound: _onSound,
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

/// «Sonidos» y la pista para elegir (04.1); con el aviso, sin pista (04.5).
class _TitleHeader extends StatelessWidget {
  const _TitleHeader({required this.tone, required this.hint});

  final AppTone tone;
  final bool hint;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$es strings = soundsStrings.sounds;
    final AppThemeColors theme = AppThemeColors.of(context);
    final bool night = tone == AppTone.night;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.margin),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: AppSpacing.s400,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                strings.title,
                style: AppTypography.title.copyWith(
                  color: night ? AppNightColors.textPrimary : theme.textPrimary,
                ),
              ),
            ),
            if (hint)
              Flexible(
                child: Text(
                  strings.hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: night
                        ? AppNightColors.textSecondary
                        : theme.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Lo que suena, el volumen, el apagado y la pausa (04.2). El nombre va en
/// Heading con el estado debajo, en vez de al lado como en Penpot: al lado,
/// los nombres largos no cabían.
class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({
    required this.snapshot,
    required this.wallClock,
    required this.onOpenTimer,
  });

  final AmbientSoundsSnapshot snapshot;
  final WallClock wallClock;
  final VoidCallback onOpenTimer;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$es strings = soundsStrings.sounds;
    final AppThemeColors theme = AppThemeColors.of(context);
    final AmbientSoundsCubit cubit = context.read<AmbientSoundsCubit>();
    final SoundSession session = snapshot.session;
    final SoundVolume volume = snapshot.preferences.volume;
    final String name = SoundLook.name(session.soundId);
    final bool playing = session.isPlaying;
    return Row(
      children: <Widget>[
        const SizedBox(width: AppLayout.margin),
        AppIcon(
          SoundLook.icon(session.soundId),
          size: AppSizes.iconLarge,
          color: theme.textBrand,
        ),
        const SizedBox(width: AppSpacing.s300),
        // El nombre arriba y el estado debajo, para que quepan los nombres
        // largos («Ruido marrón») junto al volumen.
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.heading.copyWith(
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Text(
                playing ? strings.playing : strings.paused,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s400),
        AppStepper(
          value: strings.volume(percent: volume.percent),
          semanticValue: strings.volumeSemantic(percent: volume.percent),
          decrementLabel: strings.volumeDown,
          incrementLabel: strings.volumeUp,
          onDecrement: volume.canDecrease
              ? () => cubit.changeVolume(up: false)
              : null,
          onIncrement: volume.canIncrease
              ? () => cubit.changeVolume(up: true)
              : null,
        ),
        const SizedBox(width: AppSpacing.s400),
        SizedBox(
          width: SoundsLayout.timerWidth,
          child: _TimerButton(
            snapshot: snapshot,
            wallClock: wallClock,
            onPressed: onOpenTimer,
            night: false,
          ),
        ),
        const SizedBox(width: AppSpacing.s400),
        AppIconButton(
          icon: playing ? AppIcons.pause : AppIcons.play,
          semanticLabel: playing
              ? strings.pauseSemantic(sound: name)
              : strings.resumeSemantic(sound: name),
          variant: AppButtonVariant.primary,
          onPressed: cubit.togglePause,
        ),
        const SizedBox(width: SoundsLayout.pauseRightMargin),
      ],
    );
  }
}

/// «Apagar a las 23:45» o «No se apaga»; abre 04.3.
class _TimerButton extends StatelessWidget {
  const _TimerButton({
    required this.snapshot,
    required this.wallClock,
    required this.onPressed,
    required this.night,
  });

  final AmbientSoundsSnapshot snapshot;
  final WallClock wallClock;
  final VoidCallback onPressed;
  final bool night;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$es strings = soundsStrings.sounds;
    final SoundSession session = snapshot.session;
    final Duration? remaining = session.remainingAt(snapshot.now);
    final DateTime? endsAt = remaining == null
        ? null
        : snapshot.now.add(remaining);
    final String? time = endsAt == null
        ? null
        : SoundsFormat.clock(endsAt, wallClock);
    return AppButton(
      label: time == null ? strings.stays : strings.offAt(time: time),
      semanticLabel: time == null
          ? strings.staysSemantic
          : strings.offAtSemantic(time: time),
      icon: AppIcons.hourglass,
      variant: night ? AppButtonVariant.night : AppButtonVariant.secondary,
      size: night ? AppButtonSize.large : AppButtonSize.standard,
      expand: !night,
      onPressed: onPressed,
    );
  }
}

/// «No se pudo reproducir Lluvia» con «Reintentar» (04.5).
class _FailedBanner extends StatelessWidget {
  const _FailedBanner({required this.soundId, required this.tone});

  final String? soundId;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$failed$es failedStrings =
        soundsStrings.sounds.failed;
    return AppAlertBanner(
      icon: AppIcons.volumeOff,
      title: failedStrings.title(sound: SoundLook.name(soundId)),
      message: failedStrings.message,
      actionLabel: failedStrings.retry,
      variant: tone == AppTone.night
          ? AppBannerVariant.night
          : AppBannerVariant.warning,
      onAction: context.read<AmbientSoundsCubit>().retry,
    );
  }
}

/// Los sonidos en cuadrícula, cuatro por fila a 891 (04.1).
class _SoundGrid extends StatelessWidget {
  const _SoundGrid({
    required this.catalog,
    required this.session,
    required this.tone,
    required this.onSound,
  });

  final List<AmbientSound> catalog;
  final SoundSession session;
  final AppTone tone;
  final ValueChanged<String> onSound;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$es strings = soundsStrings.sounds;
    final SoundSessionStatus status = session.status;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.s400,
      runSpacing: AppSpacing.s200,
      children: <Widget>[
        for (final AmbientSound sound in catalog)
          AppSoundTile(
            icon: SoundLook.icon(sound.id),
            name: SoundLook.name(sound.id),
            detail: switch (status) {
              SoundSessionStatus.playing when sound.id == session.soundId =>
                strings.tilePlaying,
              SoundSessionStatus.paused when sound.id == session.soundId =>
                strings.tilePaused,
              _ => SoundLook.detail(sound.id),
            },
            selected:
                sound.id == session.soundId &&
                (status == SoundSessionStatus.playing ||
                    status == SoundSessionStatus.paused),
            tone: tone,
            onTap: () => onSound(sound.id),
          ),
      ],
    );
  }
}

/// De noche, lo que suena con tres botones grandes (04.2n).
class _NightPlayer extends StatelessWidget {
  const _NightPlayer({
    required this.snapshot,
    required this.wallClock,
    required this.onOpenTimer,
    required this.onChange,
  });

  final AmbientSoundsSnapshot snapshot;
  final WallClock wallClock;
  final VoidCallback onOpenTimer;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final SoundsTranslations$sounds$es strings = soundsStrings.sounds;
    final AmbientSoundsCubit cubit = context.read<AmbientSoundsCubit>();
    final SoundSession session = snapshot.session;
    final String name = SoundLook.name(session.soundId);
    final bool playing = session.isPlaying;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        top: SoundsLayout.nightTop,
        bottom: AppSpacing.s800,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: AppIcon(
              SoundLook.icon(session.soundId),
              size: SoundsLayout.nightIconSize,
              color: AppNightColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.s400),
          Semantics(
            header: true,
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: AppTypography.display.copyWith(
                color: AppNightColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: SoundsLayout.nightButtonsGap),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.s400,
            runSpacing: AppSpacing.s400,
            children: <Widget>[
              AppButton(
                label: playing ? strings.pause : strings.resume,
                semanticLabel: playing
                    ? strings.pauseSemantic(sound: name)
                    : strings.resumeSemantic(sound: name),
                icon: playing ? AppIcons.pause : AppIcons.play,
                variant: AppButtonVariant.night,
                onPressed: cubit.togglePause,
              ),
              _TimerButton(
                snapshot: snapshot,
                wallClock: wallClock,
                onPressed: onOpenTimer,
                night: true,
              ),
              AppButton(
                label: strings.change,
                icon: AppIcons.waves,
                variant: AppButtonVariant.night,
                onPressed: onChange,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
