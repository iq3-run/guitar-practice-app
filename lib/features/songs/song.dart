import 'package:flutter/foundation.dart';

const minSpeedPercent = 25;
const maxSpeedPercent = 200;

/// Shorter loops would only stutter.
const minLoop = Duration(milliseconds: 500);

@immutable
class Song {
  const new({
    required this.id,
    required this.title,
    required this.fileName,
    this.speedPercent = 100,
    this.bpm,
    this.loopStart,
    this.loopEnd,
  });

  factory fromJson(Map<String, dynamic> json) => Song(
    id: json['id'] as int,
    title: json['title'] as String,
    fileName: json['fileName'] as String,
    speedPercent: json['speedPercent'] as int,
    bpm: json['bpm'] as int?,
    loopStart: _duration(json['loopStart']),
    loopEnd: _duration(json['loopEnd']),
  );

  static Duration? _duration(Object? ms) =>
      ms == null ? null : Duration(milliseconds: ms as int);

  final int id;
  final String title;

  /// Inside the app's own song folder. Not a full path: iOS moves the folder
  /// with every update.
  final String fileName;
  final int speedPercent;

  /// Original tempo, if the user entered it.
  final int? bpm;
  final Duration? loopStart;
  final Duration? loopEnd;

  /// The tempo at the current speed.
  int? get practiceBpm =>
      bpm == null ? null : (bpm! * speedPercent / 100).round();

  /// Whether both ends of the loop are set.
  bool get loops => loopStart != null && loopEnd != null;

  Song withSpeed(int percent) =>
      _with(speedPercent: percent.clamp(minSpeedPercent, maxSpeedPercent));

  Song withBpm(int? bpm) => _with(bpm: () => bpm);

  Song withoutLoop() => _with(loopStart: () => null, loopEnd: () => null);

  /// Sets where the loop starts; an end that no longer fits is dropped.
  Song withLoopStart(Duration at) => _with(
    loopStart: () => at,
    loopEnd: () => loopEnd != null && loopEnd! - at >= minLoop ? loopEnd : null,
  );

  /// Null when [at] is too close to the start, or there is none.
  Song? withLoopEnd(Duration at) =>
      loopStart == null || at - loopStart! < minLoop
      ? null
      : _with(loopEnd: () => at);

  Song _with({
    int? speedPercent,
    int? Function()? bpm,
    Duration? Function()? loopStart,
    Duration? Function()? loopEnd,
  }) => Song(
    id: id,
    title: title,
    fileName: fileName,
    speedPercent: speedPercent ?? this.speedPercent,
    bpm: bpm == null ? this.bpm : bpm(),
    loopStart: loopStart == null ? this.loopStart : loopStart(),
    loopEnd: loopEnd == null ? this.loopEnd : loopEnd(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'fileName': fileName,
    'speedPercent': speedPercent,
    if (bpm != null) 'bpm': bpm,
    if (loopStart != null) 'loopStart': loopStart!.inMilliseconds,
    if (loopEnd != null) 'loopEnd': loopEnd!.inMilliseconds,
  };
}
