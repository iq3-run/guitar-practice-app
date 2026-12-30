import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/clock.dart';
import 'package:guitar_practice/core/ui.dart';
import 'package:guitar_practice/features/metronome/metronome_controller.dart';
import 'package:guitar_practice/features/songs/song.dart';
import 'package:guitar_practice/features/songs/song_screen.dart';
import 'package:guitar_practice/features/songs/songs_controller.dart';
import 'package:material_ui/material_ui.dart';

class SongsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  bool _adding = false;

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _adding = true);
    try {
      // On iOS the audio type opens the music library, whose songs are mostly
      // protected; naming the formats opens the file browser instead.
      final byName = defaultTargetPlatform == TargetPlatform.iOS;
      final file = await FilePicker.pickFile(
        type: byName ? FileType.custom : FileType.audio,
        allowedExtensions: byName
            ? const ['mp3', 'm4a', 'aac', 'wav', 'flac', 'aiff']
            : null,
      );
      if (file == null || !mounted) return;
      final id = ref.read(clockProvider)().millisecondsSinceEpoch;
      await ref
          .read(songsProvider.notifier)
          .add(id, file.name, file.readAsByteStream());
    } on Object catch (e) {
      debugPrint('Adding a song failed: $e');
      messenger.showSnackBar(const SnackBar(content: Text('曲を追加できませんでした')));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _open(Song song) async {
    ref.read(metronomeProvider.notifier).stop();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SongScreen(songId: song.id)),
    );
  }

  Future<void> _remove(Song song) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('曲を外しますか？'),
        content: Text('「${song.title}」と、その速度や区間の設定を消します。元のファイルは消えません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('やめる'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('外す'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await saveWithFeedback(
      messenger,
      () => ref.read(songsProvider.notifier).remove(song),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('曲')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _adding ? null : _add,
      icon: _adding
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add),
      label: Text(_adding ? '追加しています' : '曲を追加'),
    ),
    body: AsyncBody(
      value: ref.watch(songsProvider),
      builder: (songs) => ContentList(
        children: [
          if (songs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '練習したい曲を追加すると、音の高さを変えずに速度を落としたり、'
                '苦手な区間を繰り返したりできます。\n\n'
                '端末に保存されている音楽ファイルが対象です。'
                '配信サービスの曲は使えません。',
              ),
            ),
          for (final song in songs)
            Card(
              child: ListTile(
                title: Text(song.title),
                subtitle: Text(
                  [
                    '${song.speedPercent}%',
                    if (song.practiceBpm case final bpm?) '$bpm BPM',
                    if (song.loops) '区間リピート',
                  ].join('・'),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '外す',
                  onPressed: () => _remove(song),
                ),
                onTap: () => _open(song),
              ),
            ),
        ],
      ),
    ),
  );
}
