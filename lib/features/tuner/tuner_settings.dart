import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/persisted_notifier.dart';
import 'package:guitar_practice/features/tuner/tuning.dart';

const minA4 = 430;
const maxA4 = 450;

@immutable
class TunerSettings {
  const new({this.tuning = Tuning.standard, this.a4 = 440});

  factory fromJson(Map<String, dynamic> json) => TunerSettings(
    tuning: Tuning.values.byName(json['tuning'] as String),
    a4: json['a4'] as int,
  );

  final Tuning tuning;

  /// Reference pitch in Hz.
  final int a4;

  TunerSettings copyWith({Tuning? tuning, int? a4}) => TunerSettings(
    tuning: tuning ?? this.tuning,
    a4: (a4 ?? this.a4).clamp(minA4, maxA4),
  );

  Map<String, dynamic> toJson() => {'tuning': tuning.name, 'a4': a4};
}

final tunerSettingsProvider =
    AsyncNotifierProvider<TunerSettingsController, TunerSettings>(
      TunerSettingsController.new,
    );

class TunerSettingsController extends PersistedNotifier<TunerSettings> {
  @override
  String get storageKey => 'tuner_v1';

  @override
  TunerSettings get initialValue => const TunerSettings();

  @override
  TunerSettings decode(Object? json) =>
      TunerSettings.fromJson(json! as Map<String, dynamic>);

  @override
  Object? encode(TunerSettings value) => value.toJson();

  Future<void> change(TunerSettings Function(TunerSettings) update) =>
      mutate(update);
}
