import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart';
import 'package:guitar_practice/core/audio/click_player.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/features/songs/song_player.dart';
import 'package:guitar_practice/features/tuner/microphone.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Fails writes on demand.
base class FakePreferences extends InMemorySharedPreferencesAsync {
  new([super.data = const {}]) : super.withData();

  bool failWrites = false;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    if (failWrites) throw Exception('disk full');
    return super.setString(key, value, options);
  }
}

FakePreferences installPreferences([Map<String, Object> data = const {}]) {
  final preferences = FakePreferences({...data});
  SharedPreferencesAsyncPlatform.instance = preferences;
  return preferences;
}

class FakeClickPlayer implements ClickPlayer {
  final List<Uint8List> loops = [];
  bool looping = false;
  bool fail = false;
  int chimes = 0;

  @override
  Future<void> loop(Uint8List wav) async {
    // Lets a stop come in while starting.
    await Future<void>.value();
    if (fail) throw Exception('no audio device');
    loops.add(wav);
    looping = true;
  }

  @override
  Future<void> stopLoop() async => looping = false;

  @override
  Duration? get loopPosition => looping ? Duration.zero : null;

  @override
  Future<void> playOnce(Uint8List wav) async => chimes++;
}

class FakeMicrophone implements Microphone {
  StreamController<Uint8List>? audio;
  bool allowed = true;

  bool get isOn => audio != null;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<Stream<Uint8List>> start() async =>
      (audio = StreamController()).stream;

  @override
  Future<void> stop() async {
    final closing = audio;
    audio = null;
    unawaited(closing?.close());
  }
}

class FakeSongPlayer implements SongPlayer {
  final StreamController<Duration> position = StreamController.broadcast();
  final StreamController<bool> _playing = StreamController.broadcast();
  final List<Duration> seeks = [];
  double? speed;
  bool disposed = false;

  @override
  Future<Duration?> load(String path) async => const Duration(minutes: 3);

  @override
  Future<void> play() async => _playing.add(true);

  @override
  Future<void> pause() async => _playing.add(false);

  @override
  Future<void> seek(Duration position) async {
    seeks.add(position);
    this.position.add(position);
  }

  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;

  @override
  Stream<Duration> get positions => position.stream;

  @override
  Stream<bool> get playing => _playing.stream;

  @override
  Future<void> dispose() async => disposed = true;
}

List<Override> testOverrides({
  required DateTime Function() clock,
  FakeClickPlayer? clicks,
  FakeMicrophone? microphone,
  FakeSongPlayer? song,
}) => [
  clockProvider.overrideWithValue(clock),
  clickPlayerProvider.overrideWithValue(clicks ?? FakeClickPlayer()),
  microphoneProvider.overrideWithValue(microphone ?? FakeMicrophone()),
  songPlayerFactoryProvider.overrideWithValue(() => song ?? FakeSongPlayer()),
];
