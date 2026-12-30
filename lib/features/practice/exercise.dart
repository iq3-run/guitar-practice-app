import 'package:flutter/foundation.dart';

enum ExerciseCategory {
  warmup('ウォームアップ'),
  technique('テクニック'),
  scale('スケール'),
  chord('コード');

  new(this.label);

  final String label;
}

/// Names are persisted: don't rename the values.
enum Level {
  beginner('初級'),
  intermediate('中級'),
  advanced('上級');

  new(this.label);

  final String label;
}

/// A note of a tab: string 1 (highest) to 6 (lowest), and the fret.
typedef TabNote = (int string, int fret);

/// The notes of a scale between two frets.
@immutable
class ScaleShape {
  const new({
    required this.root,
    required this.intervals,
    required this.fromFret,
    required this.toFret,
  });

  /// Pitch class, 0 for C.
  final int root;

  /// Semitones above the root.
  final Set<int> intervals;
  final int fromFret;
  final int toFret;
}

@immutable
class ChordShape {
  const new(this.name, this.frets);

  final String name;

  /// From the 6th string to the 1st; null for a string that isn't played.
  final List<int?> frets;
}

@immutable
class Exercise {
  const new({
    required this.id,
    required this.category,
    required this.level,
    required this.title,
    required this.description,
    this.bpm,
    this.tab,
    this.scale,
    this.chords = const [],
  });

  final String id;
  final ExerciseCategory category;
  final Level level;
  final String title;
  final String description;

  /// Tempo to start with, if a metronome helps.
  final int? bpm;
  final List<TabNote>? tab;
  final ScaleShape? scale;
  final List<ChordShape> chords;
}

/// Open strings of the regular tuning, 6th to 1st, as MIDI notes.
const openStrings = [40, 45, 50, 55, 59, 64];

/// Frets of [scale] on the string at [stringIndex] of [openStrings].
List<int> scaleFrets(ScaleShape scale, int stringIndex) => [
  for (var fret = scale.fromFret; fret <= scale.toFret; fret++)
    if (scale.intervals.contains(
      (openStrings[stringIndex] + fret - scale.root) % 12,
    ))
      fret,
];

/// [notes] as six lines of text, highest string on top.
String renderTab(List<TabNote> notes) {
  const names = ['e', 'B', 'G', 'D', 'A', 'E'];
  return [
    for (var string = 1; string <= 6; string++)
      [
        '${names[string - 1]}|',
        for (final (s, fret) in notes)
          if (s == string) '-$fret' else '-'.padRight('$fret'.length + 1, '-'),
        '-|',
      ].join(),
  ].join('\n');
}
