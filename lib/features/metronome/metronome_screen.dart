import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/core/value_stepper.dart';
import 'package:guitar_practice/features/metronome/metronome_panel.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';
import 'package:guitar_practice/features/metronome/tap_tempo.dart';
import 'package:material_ui/material_ui.dart';

const _subdivisions = {1: '4分', 2: '8分', 3: '3連', 4: '16分'};

class MetronomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<MetronomeScreen> createState() => _MetronomeScreenState();
}

class _MetronomeScreenState extends ConsumerState<MetronomeScreen> {
  final TapTempo _tapTempo = TapTempo();
  double? _dragged;

  void _tap() {
    final bpm = _tapTempo.tap(ref.read(clockProvider)());
    if (bpm == null) return;
    unawaited(changeMetronome(context, ref, (s) => s.copyWith(bpm: bpm)));
  }

  Future<void> _dragEnd(double bpm) async {
    await changeMetronome(context, ref, (s) => s.copyWith(bpm: bpm.round()));
    if (mounted) setState(() => _dragged = null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('メトロノーム')),
    body: AsyncBody(
      value: ref.watch(metronomeSettingsProvider),
      builder: (settings) => ContentList(
        children: [
          const SizedBox(height: 16),
          const MetronomePanel(),
          const SizedBox(height: 16),
          Slider(
            value: _dragged ?? settings.bpm.toDouble(),
            min: minBpm.toDouble(),
            max: maxBpm.toDouble(),
            label: '${(_dragged ?? settings.bpm).round()}',
            divisions: maxBpm - minBpm,
            semanticFormatterCallback: (v) => '${v.round()} BPM',
            onChanged: (v) => setState(() => _dragged = v),
            onChangeEnd: _dragEnd,
          ),
          Center(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.touch_app_outlined),
              label: const Text('拍に合わせて連打し、テンポを決める'),
              onPressed: _tap,
            ),
          ),
          const SectionTitle('1小節の拍数'),
          ValueStepper(
            name: '拍数',
            value: settings.beatsPerBar,
            min: 1,
            max: maxBeatsPerBar,
            onStep: (by) => changeMetronome(
              context,
              ref,
              (s) => s.copyWith(beatsPerBar: s.beatsPerBar + by),
            ),
            child: Text(
              '${settings.beatsPerBar}拍',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SectionTitle('刻み'),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (final MapEntry(:key, :value) in _subdivisions.entries)
                ButtonSegment(value: key, label: Text(value)),
            ],
            selected: {settings.subdivision},
            onSelectionChanged: (s) => changeMetronome(
              context,
              ref,
              (m) => m.copyWith(subdivision: s.single),
            ),
          ),
        ],
      ),
    ),
  );
}
