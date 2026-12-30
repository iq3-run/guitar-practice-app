import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/persisted_notifier.dart';
import 'package:guitar_practice/features/songs/song.dart';
import 'package:path_provider/path_provider.dart';

final songFolderProvider = FutureProvider<Directory>((ref) async {
  final support = await getApplicationSupportDirectory();
  return await Directory('${support.path}/songs').create(recursive: true);
});

final songsProvider = AsyncNotifierProvider<SongsController, List<Song>>(
  SongsController.new,
);

/// The user's practice songs, in the order they were added. Each is copied
/// into the app: what a file picker returns is only readable for a while.
class SongsController extends PersistedNotifier<List<Song>> {
  @override
  String get storageKey => 'songs_v1';

  @override
  List<Song> get initialValue => const [];

  @override
  List<Song> decode(Object? json) => [
    for (final e in decodeObjectList(json)) Song.fromJson(e),
  ];

  @override
  Object? encode(List<Song> value) => [for (final s in value) s.toJson()];

  Future<File> fileOf(Song song) async => File(
    '${(await ref.read(songFolderProvider.future)).path}/${song.fileName}',
  );

  /// [name] is the original file name, with its extension.
  Future<void> add(int id, String name, Stream<Uint8List> content) async {
    final dot = name.lastIndexOf('.');
    final hasExtension = dot > 0;
    final song = Song(
      id: id,
      title: hasExtension ? name.substring(0, dot) : name,
      fileName: hasExtension ? '$id${name.substring(dot)}' : '$id',
    );
    final file = await fileOf(song);
    try {
      final sink = file.openWrite();
      try {
        await sink.addStream(content);
      } finally {
        await sink.close();
      }
      await mutate((songs) => [...songs, song]);
    } on Object {
      await _deleteFile(file);
      rethrow;
    }
  }

  Future<void> change(int id, Song Function(Song) update) => mutate(
    (songs) => [
      for (final s in songs)
        if (s.id == id) update(s) else s,
    ],
  );

  Future<void> remove(Song song) async {
    await mutate(
      (songs) => [
        for (final s in songs)
          if (s.id != song.id) s,
      ],
    );
    await _deleteFile(await fileOf(song));
  }

  /// A leftover file only wastes space, so failing is not worth an error.
  Future<void> _deleteFile(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (e) {
      debugPrint('Deleting a song file failed: $e');
    }
  }
}
