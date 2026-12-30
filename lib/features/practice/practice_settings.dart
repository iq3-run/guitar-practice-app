import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/persisted_notifier.dart';
import 'package:guitar_practice/features/practice/exercise.dart';

const practiceMinuteChoices = [15, 30, 45, 60];

@immutable
class PracticeSettings {
  const new({this.minutes = 30, this.level = Level.beginner});

  factory fromJson(Map<String, dynamic> json) => PracticeSettings(
    minutes: json['minutes'] as int,
    level: Level.values.byName(json['level'] as String),
  );

  final int minutes;
  final Level level;

  PracticeSettings copyWith({int? minutes, Level? level}) => PracticeSettings(
    minutes: minutes ?? this.minutes,
    level: level ?? this.level,
  );

  Map<String, dynamic> toJson() => {'minutes': minutes, 'level': level.name};
}

final practiceSettingsProvider =
    AsyncNotifierProvider<PracticeSettingsController, PracticeSettings>(
      PracticeSettingsController.new,
    );

class PracticeSettingsController extends PersistedNotifier<PracticeSettings> {
  @override
  String get storageKey => 'practice_settings_v1';

  @override
  PracticeSettings get initialValue => const PracticeSettings();

  @override
  PracticeSettings decode(Object? json) =>
      PracticeSettings.fromJson(json! as Map<String, dynamic>);

  @override
  Object? encode(PracticeSettings value) => value.toJson();

  Future<void> change(PracticeSettings Function(PracticeSettings) update) =>
      mutate(update);
}
