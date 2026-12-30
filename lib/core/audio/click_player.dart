import 'dart:async';
import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

final clickPlayerProvider = Provider<ClickPlayer>((ref) => SoLoudClickPlayer());

/// Plays short generated sounds with exact timing.
abstract interface class ClickPlayer {
  /// Repeats [wav] without a gap, replacing what was looping before.
  Future<void> loop(Uint8List wav);

  Future<void> stopLoop();

  /// How far into the loop the listener currently is; null when stopped.
  Duration? get loopPosition;

  Future<void> playOnce(Uint8List wav);
}

class SoLoudClickPlayer implements ClickPlayer {
  final SoLoud _engine = SoLoud.instance;
  AudioSource? _loopSource;
  SoundHandle? _loopHandle;
  int _soundCount = 0;

  Future<AudioSource> _load(Uint8List wav, {bool autoDispose = false}) async {
    // The tuner leaves iOS set up for recording, which plays quietly.
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    if (!_engine.isInitialized) await _engine.init();
    // SoLoud identifies sounds by name, so every one needs its own.
    return await _engine.loadMem(
      'click-${_soundCount++}.wav',
      wav,
      autoDispose: autoDispose,
    );
  }

  @override
  Future<void> loop(Uint8List wav) async {
    final source = await _load(wav);
    await stopLoop();
    _loopSource = source;
    _loopHandle = _engine.play(source, looping: true);
  }

  @override
  Future<void> stopLoop() async {
    final source = _loopSource;
    _loopSource = null;
    _loopHandle = null;
    if (source != null) await _engine.disposeSource(source);
  }

  @override
  Duration? get loopPosition {
    final handle = _loopHandle;
    final source = _loopSource;
    if (handle == null || source == null) return null;
    final length = _engine.getLength(source).inMicroseconds;
    if (length == 0) return null;
    final heard =
        _engine.getPosition(handle) -
        _engine.getOutputLatency() -
        _engine.getHardwareOutputLatency();
    // Dart's % is never negative, which wraps the latency into the last bar.
    return Duration(microseconds: heard.inMicroseconds % length);
  }

  @override
  Future<void> playOnce(Uint8List wav) async {
    _engine.play(await _load(wav, autoDispose: true));
  }
}
