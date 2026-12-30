import 'dart:typed_data';

import 'package:guitar_practice/features/tuner/pitch_detector.dart';

/// New samples between two detections, about 46 ms at 44.1 kHz.
const _hop = 2048;
const _smoothing = 5;

/// Detections without a pitch before the last one is dropped, so the display
/// stays readable while a note fades out.
const _holdMisses = 30;

/// Turns raw microphone audio (mono, 16-bit little endian) into a steady
/// pitch. Emits null when nothing is being played.
Stream<double?> pitches(
  Stream<Uint8List> audio, {
  required int sampleRate,
}) async* {
  final detector = PitchDetector(sampleRate: sampleRate);
  final frame = Float64List(detector.frameLength);
  final recent = <double>[];
  int? lowByte;
  var fresh = 0;
  var filled = 0;
  var misses = 0;

  // Filled as a ring, unrolled for each detection.
  final ring = Float64List(detector.frameLength);
  var end = 0;

  await for (final chunk in audio) {
    double? latest;
    var detected = false;
    for (final byte in chunk) {
      // A sample can be split between two chunks.
      if (lowByte == null) {
        lowByte = byte;
        continue;
      }
      ring[end] = (byte << 8 | lowByte).toSigned(16) / 32768;
      lowByte = null;
      end = (end + 1) % ring.length;
      fresh++;
      if (filled < ring.length) filled++;
      if (fresh < _hop || filled < ring.length) continue;

      fresh = 0;
      for (var i = 0; i < frame.length; i++) {
        frame[i] = ring[(end + i) % ring.length];
      }
      final hz = detector.detect(frame);
      if (hz == null) {
        misses++;
        if (misses < _holdMisses) continue;
        recent.clear();
      } else {
        misses = 0;
        // More than a semitone away: another note, not a wobble.
        if (recent.isNotEmpty && (hz / recent.last - 1).abs() > 0.06) {
          recent.clear();
        }
        recent.add(hz);
        if (recent.length > _smoothing) recent.removeAt(0);
      }
      detected = true;
      latest = recent.isEmpty ? null : _median(recent);
    }
    if (detected) yield latest;
  }
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}
