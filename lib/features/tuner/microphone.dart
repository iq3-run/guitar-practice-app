import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

final microphoneProvider = Provider<Microphone>((ref) => RecordMicrophone());

abstract interface class Microphone {
  static const sampleRate = 44100;

  /// Asks the user if necessary.
  Future<bool> requestPermission();

  /// Mono 16-bit audio at [sampleRate] until [stop].
  Future<Stream<Uint8List>> start();

  Future<void> stop();
}

class RecordMicrophone implements Microphone {
  AudioRecorder? _recorder;

  @override
  Future<bool> requestPermission() =>
      (_recorder ??= AudioRecorder()).hasPermission();

  @override
  Future<Stream<Uint8List>> start() =>
      (_recorder ??= AudioRecorder()).startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          numChannels: 1,
          audioInterruption: AudioInterruptionMode.none,
          // The one source every Android device provides without automatic
          // gain and noise suppression, which would swallow a fading string.
          androidConfig: AndroidRecordConfig(
            audioSource: AndroidAudioSource.voiceRecognition,
          ),
        ),
      );

  @override
  Future<void> stop() async {
    final recorder = _recorder;
    _recorder = null;
    // Also gives the audio session back.
    await recorder?.dispose();
  }
}
