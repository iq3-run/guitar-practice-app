import 'dart:math';

import 'package:flutter/foundation.dart';

const _noteNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
];

const inTuneCents = 5;

/// e.g. 40 is `E2`.
String noteName(int midi) => '${pitchClassName(midi)}${midi ~/ 12 - 1}';

String pitchClassName(int midi) => _noteNames[midi % 12];

double midiToHz(num midi, {required int a4}) =>
    a4 * pow(2, (midi - 69) / 12).toDouble();

/// How far [hz] is above the note [midi], in hundredths of a semitone.
double centsFrom(double hz, int midi, {required int a4}) =>
    1200 * log(hz / midiToHz(midi, a4: a4)) / ln2;

/// Names are persisted: don't rename the values.
enum Tuning {
  standard('レギュラー', [40, 45, 50, 55, 59, 64]),
  halfDown('半音下げ', [39, 44, 49, 54, 58, 63]),
  wholeDown('全音下げ', [38, 43, 48, 53, 57, 62]),
  dropD('ドロップD', [38, 45, 50, 55, 59, 64]),
  openG('オープンG', [38, 43, 50, 55, 59, 62]);

  new(this.label, this.strings);

  final String label;

  /// MIDI note of every open string, from the 6th (lowest) to the 1st.
  final List<int> strings;
}

@immutable
class TunerReading {
  const new({required this.stringIndex, required this.cents});

  /// Matches [hz] with the closest string of [tuning].
  factory of(double hz, Tuning tuning, {required int a4}) {
    var best = 0;
    double centsOf(int i) => centsFrom(hz, tuning.strings[i], a4: a4);
    for (var i = 1; i < tuning.strings.length; i++) {
      if (centsOf(i).abs() < centsOf(best).abs()) best = i;
    }
    return TunerReading(stringIndex: best, cents: centsOf(best));
  }

  /// Index into [Tuning.strings].
  final int stringIndex;

  /// Positive when the string is too high.
  final double cents;

  bool get inTune => cents.abs() <= inTuneCents;
}
