import 'package:audio_playback_just_audio/audio_playback_just_audio.dart';
import 'package:audio_playback_just_audio/src/audio_backend.dart';
import 'package:audio_playback_just_audio/src/just_audio_playback.dart';
import 'package:core_audio/core_audio.dart';
import 'package:core_audio/testing.dart';
import 'package:core_di/core_di.dart';
import 'package:flutter_test/flutter_test.dart';

/// `just_audio` simulado: anota lo que se le pide y falla al cargar los
/// assets de [missing].
class FakeAudioBackend implements AudioBackend {
  FakeAudioBackend({this.missing = const <String>{}});

  final Set<String> missing;
  final List<String> calls = <String>[];
  final List<double> volumes = <double>[];
  bool playing = false;

  @override
  Future<void> load(String asset) async {
    calls.add('load $asset');
    if (missing.contains(asset)) {
      throw Exception('no existe $asset');
    }
  }

  @override
  Future<void> setLoop(bool loop) async => calls.add('loop $loop');

  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> dispose() async => calls.add('dispose');
}

void main() {
  audioPlaybackContract(
    'JustAudioPlayback',
    create: () => JustAudioPlayback(backend: FakeAudioBackend(missing: <String>{'missing.wav'}), fadeSteps: 3),
    track: const AudioTrack(id: 'bell', asset: 'bell.wav'),
    otherTrack: const AudioTrack(id: 'pulse', asset: 'pulse.wav'),
    unplayableTrack: const AudioTrack(id: 'missing', asset: 'missing.wav'),
  );

  test('reproduce el asset con bucle y sube el volumen poco a poco', () async {
    final FakeAudioBackend backend = FakeAudioBackend();
    final JustAudioPlayback player = JustAudioPlayback(backend: backend, fadeSteps: 4);

    await player.play(const AudioTrack(id: 'bell', asset: 'bell.wav'), loop: false, fadeIn: const Duration(milliseconds: 40));

    expect(backend.calls, <String>['load bell.wav', 'loop false']);
    expect(backend.playing, isTrue);
    expect(backend.volumes, <double>[0, 0.25, 0.5, 0.75, 1]);
    await player.stop();
    expect(backend.playing, isFalse);
    await player.dispose();
    await player.dispose();
    expect(backend.calls.where((String call) => call == 'dispose'), hasLength(1));
  });

  test('un fundido se corta si llega otra orden', () async {
    final FakeAudioBackend backend = FakeAudioBackend();
    final JustAudioPlayback player = JustAudioPlayback(backend: backend, fadeSteps: 4);
    await player.play(const AudioTrack(id: 'bell', asset: 'bell.wav'));

    final Future<void> fading = player.stop(fadeOut: const Duration(milliseconds: 80));
    await player.play(const AudioTrack(id: 'pulse', asset: 'pulse.wav'));
    await fading;

    expect(player.state.track?.id, 'pulse');
    expect(backend.playing, isTrue);
    await player.dispose();
  });

  test('AudioPlaybackModule da un reproductor nuevo cada vez', () async {
    final ServiceLocator services = ServiceLocator();
    await const AudioPlaybackModule(backend: FakeAudioBackend.new).register(services);

    final AudioPlayback first = services.get<AudioPlayback>();
    final AudioPlayback second = services.get<AudioPlayback>();
    expect(first, isA<JustAudioPlayback>());
    expect(identical(first, second), isFalse);
    await first.dispose();
    await second.dispose();
    await services.reset();
  });
}
