import 'package:flutter/foundation.dart';
import 'package:guitar_practice/features/practice/exercise.dart';

/// Longer than this on one exercise, and concentration suffers.
const _maxMinutes = 8;

/// Relative share of the time.
const Map<ExerciseCategory, int> _shares = {
  ExerciseCategory.warmup: 2,
  ExerciseCategory.technique: 3,
  ExerciseCategory.scale: 3,
  ExerciseCategory.chord: 4,
};

@immutable
class MenuItem {
  const new(this.exercise, this.duration);

  /// Null for practice without a given exercise.
  final Exercise? exercise;
  final Duration duration;

  String get title => exercise?.title ?? '自由練習';
}

/// Suggests a practice of exactly [minutes] (at least one per category).
/// Different values of [variation] rotate through the exercises, so using the
/// day gives a new menu every day that stays the same all day.
List<MenuItem> planMenu({
  required List<Exercise> exercises,
  required int minutes,
  required Level level,
  required int variation,
}) {
  final byCategory = _split(minutes);
  return [
    for (final MapEntry(key: category, value: total) in byCategory.entries)
      ..._pick(
        [
          for (final e in exercises)
            if (e.category == category && e.level.index <= level.index) e,
        ],
        total: total,
        level: level,
        variation: variation,
      ),
  ];
}

Map<ExerciseCategory, int> _split(int minutes) {
  final shareSum = _shares.values.reduce((a, b) => a + b);
  final result = <ExerciseCategory, int>{};
  var usedShare = 0;
  var usedMinutes = 0;
  // Rounding the running total keeps the sum exact.
  for (final MapEntry(key: category, value: share) in _shares.entries) {
    usedShare += share;
    final upTo = (minutes * usedShare / shareSum).round();
    result[category] = upTo - usedMinutes;
    usedMinutes = upTo;
  }
  return result;
}

List<MenuItem> _pick(
  List<Exercise> candidates, {
  required int total,
  required Level level,
  required int variation,
}) {
  final count = (total / _maxMinutes).ceil().clamp(1, candidates.length);
  // Those of the chosen level first, so there is always something fitting.
  final own = [
    for (final e in candidates)
      if (e.level == level) e,
  ];
  final easier = [
    for (final e in candidates)
      if (e.level != level) e,
  ];
  // With room for one only, every other day it is an easier one, to keep the
  // basics in.
  final alternates = count == 1 && easier.isNotEmpty;
  final step = alternates ? variation ~/ 2 : variation;
  final ordered = alternates && variation.isOdd
      ? _rotate(easier, step)
      : [..._rotate(own, step), ..._rotate(easier, step)];
  final chosen = ordered.take(count).toList()
    ..sort((a, b) => a.level.index.compareTo(b.level.index));
  return [
    for (final (i, exercise) in chosen.indexed)
      MenuItem(
        exercise,
        Duration(minutes: total * (i + 1) ~/ count - total * i ~/ count),
      ),
  ];
}

List<T> _rotate<T>(List<T> list, int by) {
  if (list.isEmpty) return list;
  final start = by % list.length;
  return [...list.skip(start), ...list.take(start)];
}
