import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/photo_frame_service.dart';
import '../../i18n/strings.g.dart';
import '../common/photo_frame_cubit.dart';
import '../common/photo_frame_format.dart';
import '../common/photo_frame_header.dart';

/// Medidas de las fotos que no son tokens (06.1).
abstract final class PhotoFrameLayout {
  /// Donde empiezan los pasos de 06.1, desde el borde izquierdo.
  static const double stepsLeft = 400;

  /// Círculo del icono de 06.1.
  static const double emptyIconCircle = 80;

  /// Icono de 06.1.
  static const double emptyIconSize = 40;

  /// Ancho de la nota de 06.1, que pasa a dos líneas.
  static const double emptyNoteWidth = 300;

  /// Círculo del número de cada paso.
  static const double stepCircle = 44;

  /// Del círculo al texto de cada paso.
  static const double stepTextGap = 16;

  /// Lo que baja el texto de un paso respecto a su círculo.
  static const double stepTextTop = 10;

  /// De un paso al siguiente.
  static const double stepPitch = 72;
}

/// Fotos: la carpeta vacía con los pasos para copiar por USB (06.1), los
/// ajustes de la presentación (06.2) o, sin permiso, el aviso para darlo
/// (06.3). Al volver a la app (de los ajustes del sistema, por ejemplo)
/// mira otra vez el permiso.
///
/// Con [onOpenFolder], 06.1 y 06.2 llevan arriba a la derecha «Abrir
/// carpeta» (no está en Penpot). Si ninguna app la abre, lo dice abajo.
class PhotoFrameScreen extends StatefulWidget {
  const PhotoFrameScreen({
    super.key,
    required this.onBack,
    required this.onOpenInterval,
    required this.onOpenOrder,
    this.onOpenFolder,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenInterval;
  final VoidCallback onOpenOrder;

  /// Abre la carpeta en otra app; `false` si ninguna puede.
  final Future<bool> Function()? onOpenFolder;

  @override
  State<PhotoFrameScreen> createState() => _PhotoFrameScreenState();
}

class _PhotoFrameScreenState extends State<PhotoFrameScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => context.read<PhotoFrameCubit>().refreshAccess());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openFolder(Future<bool> Function() open) async {
    if (await open() || !mounted) {
      return;
    }
    final AppThemeColors theme = AppThemeColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: theme.bgSurfaceRaised,
        content: Text(
          photosStrings.photos.folder.unavailable,
          style: AppTypography.body.copyWith(color: theme.textPrimary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Future<bool> Function()? open = widget.onOpenFolder;
    final Widget? openFolder = open == null ? null : _OpenFolderButton(onPressed: () => unawaited(_openFolder(open)));
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<PhotoFrameCubit, PhotoFrameSnapshot>(
          builder: (BuildContext context, PhotoFrameSnapshot snapshot) {
            if (!snapshot.loaded) {
              return const SizedBox.shrink();
            }
            if (!snapshot.access.isGranted) {
              return _PermissionView(onNotNow: widget.onBack);
            }
            if (snapshot.photoCount == 0) {
              return _EmptyFolderView(onBack: widget.onBack, openFolder: openFolder);
            }
            return _SettingsView(
              snapshot: snapshot,
              onBack: widget.onBack,
              onOpenInterval: widget.onOpenInterval,
              onOpenOrder: widget.onOpenOrder,
              openFolder: openFolder,
            );
          },
        ),
      ),
    );
  }
}

/// «Abrir carpeta», en la cabecera de 06.1 y 06.2.
class _OpenFolderButton extends StatelessWidget {
  const _OpenFolderButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final PhotosTranslations$photos$folder$es folderStrings = photosStrings.photos.folder;
    return AppButton(
      label: folderStrings.open,
      semanticLabel: folderStrings.openSemantic,
      icon: AppIcons.folderOpen,
      variant: AppButtonVariant.secondary,
      size: AppButtonSize.standard,
      onPressed: onPressed,
    );
  }
}

/// Sin permiso (06.3).
class _PermissionView extends StatelessWidget {
  const _PermissionView({required this.onNotNow});

  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final PhotosTranslations$photos$permission$es permissionStrings = photosStrings.photos.permission;
    return AppFullScreenAlert(
      icon: AppIcons.folder,
      title: permissionStrings.title,
      subtitle: permissionStrings.message,
      primary: AppAlertAction(
        label: permissionStrings.grant,
        icon: AppIcons.lockOpen,
        onPressed: context.read<PhotoFrameCubit>().requestAccess,
      ),
      secondary: AppAlertAction(label: permissionStrings.notNow, icon: AppIcons.x, onPressed: onNotNow),
    );
  }
}

/// La carpeta vacía (06.1).
class _EmptyFolderView extends StatelessWidget {
  const _EmptyFolderView({required this.onBack, this.openFolder});

  final VoidCallback onBack;
  final Widget? openFolder;

  @override
  Widget build(BuildContext context) {
    final PhotosTranslations$photos$es photoStrings = photosStrings.photos;
    final PhotosTranslations$photos$empty$es emptyStrings = photoStrings.empty;
    final AppThemeColors theme = AppThemeColors.of(context);
    final TextStyle brandStyle = AppTypography.body.copyWith(color: theme.textBrand);
    final List<String> steps = <String>[emptyStrings.step1, emptyStrings.step2, emptyStrings.step3, emptyStrings.step4];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PhotoFrameHeader(
          title: photoStrings.title,
          summary: emptyStrings.summary,
          backLabel: photoStrings.back,
          onBack: onBack,
          trailing: openFolder,
        ),
        Expanded(
          child: Stack(
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    width: PhotoFrameLayout.stepsLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s600, AppLayout.margin, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: PhotoFrameLayout.emptyIconCircle,
                            height: PhotoFrameLayout.emptyIconCircle,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: theme.bgSurfaceSunken, shape: BoxShape.circle),
                            child: AppIcon(AppIcons.usb, size: PhotoFrameLayout.emptyIconSize, color: theme.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.s500),
                          Semantics(
                            header: true,
                            child: Text(emptyStrings.title, style: AppTypography.title.copyWith(color: theme.textPrimary)),
                          ),
                          const SizedBox(height: AppSpacing.s200),
                          SizedBox(
                            width: PhotoFrameLayout.emptyNoteWidth,
                            child: Text(emptyStrings.note, style: AppTypography.body.copyWith(color: theme.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(0, AppSpacing.s400, AppLayout.margin, AppSpacing.s400),
                      child: Column(
                        children: <Widget>[
                          for (int index = 0; index < steps.length; index++)
                            _Step(number: index + 1, text: steps[index]),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // Como en Penpot, el estado pasa por debajo de los pasos: en la
              // columna izquierda no cabe en una línea.
              Positioned(
                left: AppLayout.margin,
                bottom: AppSpacing.s800,
                child: Row(
                  spacing: AppSpacing.s200,
                  children: <Widget>[
                    AppIcon(AppIcons.folderOpen, color: theme.textBrand),
                    Text(emptyStrings.searching, style: brandStyle),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Un paso numerado de 06.1.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final AppThemeColors theme = AppThemeColors.of(context);
    return Semantics(
      label: photosStrings.photos.empty.stepSemantic(number: number, text: text),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PhotoFrameLayout.stepPitch),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: PhotoFrameLayout.stepCircle,
              height: PhotoFrameLayout.stepCircle,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: theme.bgBrandSubtle, shape: BoxShape.circle),
              child: Text('$number', style: AppTypography.labelLarge.copyWith(color: theme.textBrand)),
            ),
            const SizedBox(width: PhotoFrameLayout.stepTextGap),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: PhotoFrameLayout.stepTextTop),
                child: Text(text, style: AppTypography.bodyLarge.copyWith(color: theme.textPrimary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Los ajustes de la presentación (06.2).
class _SettingsView extends StatelessWidget {
  const _SettingsView({
    required this.snapshot,
    required this.onBack,
    required this.onOpenInterval,
    required this.onOpenOrder,
    this.openFolder,
  });

  final PhotoFrameSnapshot snapshot;
  final VoidCallback onBack;
  final VoidCallback onOpenInterval;
  final VoidCallback onOpenOrder;
  final Widget? openFolder;

  @override
  Widget build(BuildContext context) {
    final PhotosTranslations$photos$es photoStrings = photosStrings.photos;
    final PhotosTranslations$photos$settings$es settingsStrings = photoStrings.settings;
    final PhotoFrameCubit cubit = context.read<PhotoFrameCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PhotoFrameHeader(
          title: photoStrings.title,
          summary: photoStrings.summary(n: snapshot.photoCount),
          backLabel: photoStrings.back,
          onBack: onBack,
          trailing: openFolder,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppLayout.margin, AppSpacing.s400, AppLayout.margin, AppSpacing.s800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s400,
              children: <Widget>[
                AppSettingsRow(
                  icon: AppIcons.timer,
                  title: settingsStrings.interval,
                  value: PhotoFrameFormat.every(snapshot.settings.interval),
                  onTap: onOpenInterval,
                ),
                AppSettingsRow(
                  icon: AppIcons.repeat,
                  title: settingsStrings.order,
                  value: PhotoFrameFormat.order(snapshot.settings.order),
                  onTap: onOpenOrder,
                ),
                AppSettingsRow(
                  icon: AppIcons.sun,
                  title: settingsStrings.show,
                  subtitle: settingsStrings.showDetail,
                  switchValue: snapshot.settings.showPhotos,
                  onSwitchChanged: cubit.setShowPhotos,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
