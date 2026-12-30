import 'dart:math';
import 'dart:typed_data';

/// Below the lowest string of common dropped tunings.
const _minHz = 55.0;
const _maxHz = 1400.0;

/// Below this the room is considered silent (full scale is 1).
const _silence = 0.004;

/// How unlike itself one period later the sound may be; higher accepts more
/// noise but also more wrong octaves.
const _threshold = 0.15;

/// Finds the pitch of a plucked string with the YIN algorithm
/// (de Cheveigné & Kawahara, 2002).
class PitchDetector {
  new({required this.sampleRate})
    : _maxLag = (sampleRate / _minHz).ceil(),
      _minLag = (sampleRate / _maxHz).floor();

  static const _window = 2048;

  final int sampleRate;
  final int _maxLag;
  final int _minLag;

  /// Samples [detect] looks at.
  int get frameLength => _window + _maxLag + 1;

  /// The pitch in Hz of the first [frameLength] of [samples], or null when
  /// there is no clear one.
  double? detect(Float64List samples) {
    var energy = 0.0;
    for (var i = 0; i < _window; i++) {
      energy += samples[i] * samples[i];
    }
    if (sqrt(energy / _window) < _silence) return null;

    // Cumulative mean normalized difference for every lag.
    final diff = Float64List(_maxLag + 2);
    diff[0] = 1;
    var sum = 0.0;
    for (var lag = 1; lag <= _maxLag + 1; lag++) {
      var d = 0.0;
      for (var i = 0; i < _window; i++) {
        final delta = samples[i] - samples[i + lag];
        d += delta * delta;
      }
      sum += d;
      diff[lag] = sum == 0 ? 1 : d * lag / sum;
    }

    for (var lag = _minLag; lag <= _maxLag; lag++) {
      if (diff[lag] >= _threshold) continue;
      // The first dip is the period; later ones are multiples of it.
      while (lag < _maxLag && diff[lag + 1] < diff[lag]) {
        lag++;
      }
      return sampleRate / _refine(diff, lag);
    }
    return null;
  }

  /// Fits a parabola through the dip: whole lags alone would be tens of
  /// cents apart on the high strings.
  static double _refine(Float64List diff, int lag) {
    final (a, b, c) = (diff[lag - 1], diff[lag], diff[lag + 1]);
    final curve = a - 2 * b + c;
    return curve == 0 ? lag.toDouble() : lag + (a - c) / (2 * curve);
  }
}
