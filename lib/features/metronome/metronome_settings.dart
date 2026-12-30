import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/persisted_notifier.dart';

const minBpm = 30;
const maxBpm = 250;
const maxBeatsPerBar = 12;
const maxSubdivision = 4;

@immutable
class MetronomeSettings {
  const new({this.bpm = 80, this.beatsPerBar = 4, this.subdivision = 1});

  factory fromJson(Map<String, dynamic> json) => MetronomeSettings(
    bpm: json['bpm'] as int,
    beatsPerBar: json['beatsPerBar'] as int,
    subdivision: json['subdivision'] as int,
  );

  final int bpm;
  final int beatsPerBar;

  /// Clicks per beat.
  final int subdivision;

  MetronomeSettings copyWith({int? bpm, int? beatsPerBar, int? subdivision}) =>
      MetronomeSettings(
        bpm: (bpm ?? this.bpm).clamp(minBpm, maxBpm),
        beatsPerBar: (beatsPerBar ?? this.beatsPerBar).clamp(1, maxBeatsPerBar),
        subdivision: (subdivision ?? this.subdivision).clamp(1, maxSubdivision),
      );

  Map<String, dynamic> toJson() => {
    'bpm': bpm,
    'beatsPerBar': beatsPerBar,
    'subdivision': subdivision,
  };
}

final metronomeSettingsProvider =
    AsyncNotifierProvider<MetronomeSettingsController, MetronomeSettings>(
      MetronomeSettingsController.new,
    );

class MetronomeSettingsController extends PersistedNotifier<MetronomeSettings> {
  @override
  String get storageKey => 'metronome_v1';

  @override
  MetronomeSettings get initialValue => const MetronomeSettings();

  @override
  MetronomeSettings decode(Object? json) =>
      MetronomeSettings.fromJson(json! as Map<String, dynamic>);

  @override
  Object? encode(MetronomeSettings value) => value.toJson();

  Future<void> change(MetronomeSettings Function(MetronomeSettings) update) =>
      mutate(update);
}
