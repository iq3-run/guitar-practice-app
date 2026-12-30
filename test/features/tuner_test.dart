import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/features/tuner/pitch_detector.dart';
import 'package:guitar_practice/features/tuner/pitch_stream.dart';
import 'package:guitar_practice/features/tuner/tuning.dart';

const _rate = 44100;

/// A plucked string: overtones, the second one louder than the fundamental
/// as on the low strings of a phone recording, and some noise.
Float64List _pluck(double hz, int length) {
  final random = Random(1);
  return Float64List.fromList([
    for (var i = 0; i < length; i++)
      0.10 * sin(2 * pi * hz * i / _rate) +
          0.20 * sin(2 * pi * hz * 2 * i / _rate + 1) +
          0.08 * sin(2 * pi * hz * 3 * i / _rate + 2) +
          0.01 * (random.nextDouble() - 0.5),
  ]);
}

Uint8List _pcm(Float64List samples) {
  final data = ByteData(samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  final detector = PitchDetector(sampleRate: _rate);

  test('finds every string of every tuning within 2 cents', () {
    for (final midi in {for (final t in Tuning.values) ...t.strings}) {
      for (final detune in [-30, 0, 30]) {
        final hz = midiToHz(midi + detune / 100, a4: 440);
        final found = detector.detect(_pluck(hz, detector.frameLength));
        expect(found, isNotNull, reason: noteName(midi));
        expect(
          centsFrom(found!, midi, a4: 440),
          closeTo(detune, 2),
          reason: '${noteName(midi)} $detune',
        );
      }
    }
  });

  test('silence and noise have no pitch', () {
    final length = detector.frameLength;
    expect(detector.detect(Float64List(length)), isNull);
    final random = Random(2);
    final noise = Float64List.fromList([
      for (var i = 0; i < length; i++) random.nextDouble() - 0.5,
    ]);
    expect(detector.detect(noise), isNull);
  });

  test('the stream copes with samples split between chunks', () async {
    final bytes = _pcm(_pluck(110, _rate ~/ 2));
    final chunks = [
      for (var i = 0; i < bytes.length; i += 1001)
        Uint8List.sublistView(bytes, i, min(i + 1001, bytes.length)),
    ];
    final found = await pitches(
      Stream.fromIterable(chunks),
      sampleRate: _rate,
    ).toList();
    expect(found, isNotEmpty);
    expect(found.last, closeTo(110, 0.2));
  });

  test('holds the pitch briefly, then clears it in silence', () async {
    final found = await pitches(
      Stream.fromIterable([
        _pcm(_pluck(110, _rate ~/ 2)),
        for (var i = 0; i < 40; i++) Uint8List(2048 * 2),
      ]),
      sampleRate: _rate,
    ).toList();
    expect(found.first, isNotNull);
    expect(found.last, isNull);
  });

  test('matches the closest string', () {
    final reading = TunerReading.of(108, Tuning.standard, a4: 440);
    expect(noteName(Tuning.standard.strings[reading.stringIndex]), 'A2');
    expect(reading.cents, closeTo(-31.8, 0.1));
    expect(reading.inTune, isFalse);
    expect(TunerReading.of(108, Tuning.standard, a4: 432).inTune, isTrue);
  });
}
