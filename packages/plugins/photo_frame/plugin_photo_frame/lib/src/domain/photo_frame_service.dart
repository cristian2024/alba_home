import 'dart:async';

import 'package:core_photo_source/core_photo_source.dart';
import 'package:core_utils/core_utils.dart';
import 'package:equatable/equatable.dart';
import 'package:photo_frame_contract/photo_frame_contract.dart';
import 'package:photo_frame_domain/photo_frame_domain.dart';

/// Lo que ven las pantallas de las fotos.
class PhotoFrameSnapshot extends Equatable {
  const PhotoFrameSnapshot({
    this.loaded = false,
    this.access = PhotoAccess.denied,
    this.photoCount = 0,
    this.settings = const PhotoFrameSettings(),
    this.current,
  });

  /// Si ya se leyeron el permiso y la carpeta por primera vez.
  final bool loaded;
  final PhotoAccess access;
  final int photoCount;
  final PhotoFrameSettings settings;

  /// La foto que toca, aunque el reloj no la muestre ([PhotoFrameSettings.showPhotos]).
  final PhotoFile? current;

  /// La que ve el reloj: ninguna si no se muestran fotos o no hay.
  CurrentPhoto? get shown {
    final PhotoFile? photo = current;
    return settings.showPhotos && photo != null ? CurrentPhoto(id: photo.id, filePath: photo.path) : null;
  }

  PhotoFrameSnapshot copyWith({
    bool? loaded,
    PhotoAccess? access,
    int? photoCount,
    PhotoFrameSettings? settings,
    PhotoFile? Function()? current,
  }) =>
      PhotoFrameSnapshot(
        loaded: loaded ?? this.loaded,
        access: access ?? this.access,
        photoCount: photoCount ?? this.photoCount,
        settings: settings ?? this.settings,
        current: current == null ? this.current : current(),
      );

  @override
  List<Object?> get props => <Object?>[loaded, access, photoCount, settings, current];
}

/// Reparte las fotos de [PhotoSource] según los ajustes y publica la que
/// toca: es la [CurrentPhotoQuery] que registra el plugin para el reloj.
///
/// La foto cambia con [tick], que el plugin llama cada poco, y cuando cambian
/// las fotos de la carpeta o los ajustes. Guarda por dónde va para seguir ahí
/// tras reiniciar.
class PhotoFrameService implements CurrentPhotoQuery {
  PhotoFrameService({required PhotoSource source, required PhotoFrameRepository repository, required Clock clock})
      : _source = source,
        _repository = repository,
        _clock = clock;

  final PhotoSource _source;
  final PhotoFrameRepository _repository;
  final Clock _clock;
  final StreamController<PhotoFrameSnapshot> _changes = StreamController<PhotoFrameSnapshot>.broadcast();
  StreamSubscription<List<PhotoFile>>? _photosSubscription;
  List<PhotoFile> _photos = const <PhotoFile>[];
  SlideshowProgress _progress = SlideshowProgress.start();
  PhotoFrameSnapshot _current = const PhotoFrameSnapshot();

  PhotoFrameSnapshot get current => _current;

  /// Cada cambio de [current].
  Stream<PhotoFrameSnapshot> get changes => _changes.stream;

  /// Lee los ajustes, el permiso y la carpeta. Termina con la primera lectura
  /// de la carpeta hecha, para que el reloj tenga la foto desde el principio.
  Future<void> start() async {
    _progress = await _repository.getProgress();
    _set(_current.copyWith(settings: await _repository.getSettings(), access: await _source.access()));
    await _watchPhotos();
    _set(_current.copyWith(loaded: true));
  }

  /// Vuelve a mirar la carpeta desde cero: al empezar y al conseguir permiso.
  Future<void> _watchPhotos() async {
    final Completer<void> first = Completer<void>();
    final StreamSubscription<List<PhotoFile>>? previous = _photosSubscription;
    _photosSubscription = _source.watchPhotos().listen((List<PhotoFile> photos) async {
      _photos = photos;
      // Las fotos aparecen o desaparecen también al dar o quitar el permiso
      // desde los ajustes del sistema.
      _set(_current.copyWith(access: await _source.access(), photoCount: photos.length));
      await _advance();
      if (!first.isCompleted) {
        first.complete();
      }
    });
    if (previous != null) {
      unawaited(previous.cancel());
    }
    await first.future;
  }

  /// Pasa a la foto siguiente si ya toca.
  Future<void> tick() => _advance();

  Future<void> _advance() async {
    final SlideshowStep step = Slideshow.advance(
      photos: _photos,
      settings: _current.settings,
      progress: _progress,
      now: _clock.nowUtc(),
    );
    if (step.progress != _progress) {
      _progress = step.progress;
      await _repository.saveProgress(step.progress);
    }
    _set(_current.copyWith(current: () => step.photo));
  }

  Future<void> setInterval(PhotoInterval interval) => _saveSettings(_current.settings.copyWith(interval: interval));

  /// Cambia el orden. La foto que se ve sigue hasta que toque la siguiente.
  Future<void> setOrder(PhotoOrder order) => _saveSettings(_current.settings.copyWith(order: order));

  Future<void> setShowPhotos(bool show) => _saveSettings(_current.settings.copyWith(showPhotos: show));

  Future<void> _saveSettings(PhotoFrameSettings settings) async {
    if (settings == _current.settings) {
      return;
    }
    await _repository.saveSettings(settings);
    _set(_current.copyWith(settings: settings));
  }

  /// Pide el permiso (06.3). Si se da, lee la carpeta al momento.
  Future<void> requestAccess() async => _accessChanged(await _source.requestAccess());

  /// Vuelve a mirar el permiso, por ejemplo al volver de los ajustes del
  /// sistema.
  Future<void> refreshAccess() async => _accessChanged(await _source.access());

  Future<void> _accessChanged(PhotoAccess access) async {
    final bool granted = access.isGranted && !_current.access.isGranted;
    _set(_current.copyWith(access: access));
    if (granted) {
      await _watchPhotos();
    }
  }

  @override
  Stream<CurrentPhoto?> watchCurrentPhoto() {
    CurrentPhoto? last;
    StreamSubscription<PhotoFrameSnapshot>? subscription;
    late final StreamController<CurrentPhoto?> controller;
    controller = StreamController<CurrentPhoto?>(
      onListen: () {
        last = _current.shown;
        controller.add(last);
        subscription = _changes.stream.listen((PhotoFrameSnapshot snapshot) {
          final CurrentPhoto? shown = snapshot.shown;
          if (shown != last) {
            last = shown;
            controller.add(shown);
          }
        }, onDone: controller.close);
      },
      // No devuelve el futuro de cancel(): `first` lo esperaría y, con el
      // reloj simulado de testWidgets, no se completa.
      onCancel: () {
        unawaited(subscription?.cancel());
      },
    );
    return controller.stream;
  }

  void _set(PhotoFrameSnapshot snapshot) {
    if (snapshot == _current) {
      return;
    }
    _current = snapshot;
    if (!_changes.isClosed) {
      _changes.add(snapshot);
    }
  }

  Future<void> dispose() async {
    unawaited(_photosSubscription?.cancel());
    _photosSubscription = null;
    await _changes.close();
  }
}
