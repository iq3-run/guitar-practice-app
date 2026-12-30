import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/format.dart';
import 'package:guitar_practice/core/keep_screen_on.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/core/value_stepper.dart';
import 'package:guitar_practice/features/metronome/metronome_settings.dart';
import 'package:guitar_practice/features/songs/song.dart';
import 'package:guitar_practice/features/songs/song_player.dart';
import 'package:guitar_practice/features/songs/songs_controller.dart';
import 'package:material_ui/material_ui.dart';

const _skip = Duration(seconds: 5);
const _defaultBpm = 100;

class SongScreen extends ConsumerStatefulWidget {
  const new({required this.songId, super.key});

  final int songId;

  @override
  ConsumerState<SongScreen> createState() => _SongScreenState();
}

class _SongScreenState extends ConsumerState<SongScreen> {
  late final SongPlayer _player = ref.read(songPlayerFactoryProvider)();
  late final AppLifecycleListener _lifecycle;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _ready = false;
  bool _failed = false;
  bool _playing = false;
  bool _jumping = false;
  Duration _position = Duration.zero;
  Duration _length = Duration.zero;
  double? _dragged;
  Timer? _loopTimer;

  Song? get _song => ref
      .read(songsProvider)
      .value
      ?.where((s) => s.id == widget.songId)
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _player.pause);
    _subscriptions
      ..add(_player.positions.listen(_onPosition))
      ..add(_player.playing.listen(_onPlaying));
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _loopTimer?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final song = _song!;
      final file = await ref.read(songsProvider.notifier).fileOf(song);
      final length = await _player.load(file.path);
      await _player.setSpeed(song.speedPercent / 100);
      if (!mounted) return;
      setState(() {
        _length = length ?? Duration.zero;
        _ready = true;
      });
    } on Object catch (e) {
      debugPrint('Loading a song failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onPlaying(bool playing) {
    if (!playing) _loopTimer?.cancel();
    setState(() => _playing = playing);
  }

  void _onPosition(Duration position) {
    setState(() => _position = position);
    _loopTimer?.cancel();
    final song = _song;
    if (song == null || !song.loops || !_playing || _jumping) return;
    // Positions come up to 100 ms apart, which is 200 ms of music at double
    // speed. Waiting for the next one would overshoot, so time the jump.
    final left = (song.loopEnd! - position) * (100 / song.speedPercent);
    if (left <= Duration.zero) {
      unawaited(_seek(song.loopStart!));
    } else {
      _loopTimer = Timer(left, () => _seek(song.loopStart!));
    }
  }

  Future<void> _seek(Duration to) async {
    // Positions from before the jump still arrive until it is done.
    _jumping = true;
    _loopTimer?.cancel();
    try {
      await _player.seek(to);
    } finally {
      _jumping = false;
    }
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    final song = _song;
    if (song != null &&
        song.loops &&
        (_position < song.loopStart! || _position >= song.loopEnd!)) {
      await _seek(song.loopStart!);
    }
    await _player.play();
  }

  void _skipBy(Duration by) {
    final to = _position + by;
    unawaited(
      _seek(
        to.isNegative
            ? Duration.zero
            : to > _length
            ? _length
            : to,
      ),
    );
  }

  Future<void> _change(Song Function(Song) update) async {
    final saved = await saveWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref.read(songsProvider.notifier).change(widget.songId, update),
    );
    final song = _song;
    if (!saved || !mounted || song == null) return;
    // It was timed for the old speed and section; the next position sets it
    // again.
    _loopTimer?.cancel();
    await _player.setSpeed(song.speedPercent / 100);
  }

  void _setLoopEnd(Song song) {
    if (song.withLoopEnd(_position) != null) {
      final at = _position;
      unawaited(_change((s) => s.withLoopEnd(at) ?? s));
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('終わりは、始まりより後ろの位置で押してください')));
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the settings change; _song reads the same value.
    ref.watch(songsProvider);
    final song = _song;
    return Scaffold(
      appBar: AppBar(title: Text(song?.title ?? '')),
      body: KeepScreenOn(
        active: _playing,
        child: song == null || _failed
            ? const Center(child: Text('この曲を再生できませんでした。'))
            : !_ready
            ? const Center(child: CircularProgressIndicator())
            : ContentList(
                children: [
                  const SizedBox(height: 16),
                  _transport(song),
                  const SectionTitle('速さ'),
                  ..._speed(song),
                  const SectionTitle('元のテンポ'),
                  _tempo(song),
                  const SectionTitle('区間リピート'),
                  _loop(song),
                ],
              ),
      ),
    );
  }

  Widget _transport(Song song) {
    final max = _length.inMilliseconds.toDouble();
    return Column(
      children: [
        Slider(
          value: (_dragged ?? _position.inMilliseconds.toDouble()).clamp(
            0,
            max,
          ),
          max: max,
          semanticFormatterCallback: (v) =>
              formatClock(Duration(milliseconds: v.round())),
          onChanged: max == 0 ? null : (v) => setState(() => _dragged = v),
          onChangeEnd: (v) async {
            await _seek(Duration(milliseconds: v.round()));
            if (mounted) setState(() => _dragged = null);
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatClock(_position)),
              Text(formatClock(_length)),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.replay_5),
              iconSize: 32,
              tooltip: '5秒戻る',
              onPressed: () => _skipBy(-_skip),
            ),
            const SizedBox(width: 16),
            IconButton.filled(
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              iconSize: 44,
              tooltip: _playing ? '一時停止' : '再生',
              onPressed: _togglePlay,
            ),
            const SizedBox(width: 16),
            IconButton(
              icon: const Icon(Icons.forward_5),
              iconSize: 32,
              tooltip: '5秒進む',
              onPressed: () => _skipBy(_skip),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _speed(Song song) => [
    ValueStepper(
      name: '速さ',
      value: song.speedPercent,
      min: minSpeedPercent,
      max: maxSpeedPercent,
      onStep: (by) => _change((s) => s.withSpeed(s.speedPercent + by)),
      child: SizedBox(
        width: 150,
        child: Column(
          children: [
            Text(
              '${song.speedPercent}%',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (song.practiceBpm case final bpm?) Text('$bpm BPM'),
          ],
        ),
      ),
    ),
    const SizedBox(height: 8),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        for (final percent in const [50, 70, 80, 90, 100])
          ChoiceChip(
            label: Text('$percent%'),
            showCheckmark: false,
            selected: song.speedPercent == percent,
            onSelected: (_) => _change((s) => s.withSpeed(percent)),
          ),
      ],
    ),
  ];

  Widget _tempo(Song song) {
    final bpm = song.bpm;
    if (bpm == null) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: const Text('曲のテンポを入れると、今の速さが何BPMかわかります。'),
        trailing: TextButton(
          onPressed: () => _change((s) => s.withBpm(_defaultBpm)),
          child: const Text('入力'),
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: ValueStepper(
            name: '元のテンポ',
            value: bpm,
            min: minBpm,
            max: maxBpm,
            onStep: (by) => _change(
              (s) => s.withBpm(
                ((s.bpm ?? _defaultBpm) + by).clamp(minBpm, maxBpm),
              ),
            ),
            child: Text(
              '$bpm BPM',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: '元のテンポを消す',
          onPressed: () => _change((s) => s.withBpm(null)),
        ),
      ],
    );
  }

  Widget _loop(Song song) => Column(
    children: [
      Text(
        song.loopStart == null
            ? '再生しながら、繰り返したいところで「ここから」「ここまで」を押します。'
            : [
                formatClock(song.loopStart!),
                switch (song.loopEnd) {
                  null => '（終わりを選んでください）',
                  final end => formatClock(end),
                },
              ].join(' 〜 '),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: () {
              final at = _position;
              unawaited(_change((s) => s.withLoopStart(at)));
            },
            child: const Text('ここから'),
          ),
          OutlinedButton(
            onPressed: song.loopStart == null ? null : () => _setLoopEnd(song),
            child: const Text('ここまで'),
          ),
          TextButton(
            onPressed: song.loopStart == null
                ? null
                : () => _change((s) => s.withoutLoop()),
            child: const Text('解除'),
          ),
        ],
      ),
    ],
  );
}
