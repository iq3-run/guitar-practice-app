import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

final songPlayerFactoryProvider = Provider<SongPlayer Function()>(
  (ref) => JustAudioSongPlayer.new,
);

abstract interface class SongPlayer {
  /// Returns the length, or null if the format doesn't tell.
  Future<Duration?> load(String path);

  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);

  /// Changes the speed but not the pitch.
  Future<void> setSpeed(double speed);

  Stream<Duration> get positions;

  /// False again once the end is reached.
  Stream<bool> get playing;
  Future<void> dispose();
}

class JustAudioSongPlayer implements SongPlayer {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<Duration?> load(String path) async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    return await _player.setFilePath(path);
  }

  @override
  Future<void> play() async {
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }
    // Its future only completes when playback ends.
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Stream<Duration> get positions => _player.createPositionStream(
    minPeriod: const Duration(milliseconds: 30),
    maxPeriod: const Duration(milliseconds: 100),
  );

  @override
  Stream<bool> get playing => _player.playerStateStream
      .map((s) => s.playing && s.processingState != ProcessingState.completed)
      .distinct();

  @override
  Future<void> dispose() => _player.dispose();
}
