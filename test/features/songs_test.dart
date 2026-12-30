import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guitar_practice/features/songs/song.dart';
import 'package:guitar_practice/features/songs/songs_controller.dart';

import '../fakes.dart';

void main() {
  const song = Song(id: 1, title: 'a', fileName: '1.mp3');

  test('speed is limited and gives the practice tempo', () {
    expect(song.withSpeed(10).speedPercent, minSpeedPercent);
    expect(song.withBpm(120).withSpeed(75).practiceBpm, 90);
    expect(song.practiceBpm, isNull);
  });

  test('the loop always has its end after its start', () {
    final looped = song
        .withLoopStart(const Duration(seconds: 10))
        .withLoopEnd(const Duration(seconds: 20))!;
    expect(looped.loops, isTrue);
    expect(looped.withLoopEnd(const Duration(seconds: 10)), isNull);
    expect(looped.withLoopStart(const Duration(seconds: 15)).loops, isTrue);
    expect(looped.withLoopStart(const Duration(seconds: 25)).loops, isFalse);
    expect(song.withLoopEnd(const Duration(seconds: 5)), isNull);
  });

  test('survives storage', () {
    final full = song
        .withBpm(120)
        .withLoopStart(const Duration(seconds: 1))
        .withLoopEnd(const Duration(seconds: 2))!;
    expect(Song.fromJson(full.toJson()).toJson(), full.toJson());
    expect(Song.fromJson(song.toJson()).toJson(), song.toJson());
  });

  group('files', () {
    late Directory folder;
    late ProviderContainer container;
    late FakePreferences preferences;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('songs');
      addTearDown(() => folder.deleteSync(recursive: true));
      preferences = installPreferences();
      container = ProviderContainer.test(
        overrides: [songFolderProvider.overrideWith((ref) async => folder)],
      );
    });

    Stream<Uint8List> content() => Stream.value(Uint8List.fromList([1, 2]));

    test('are copied on adding and deleted on removing', () async {
      final songs = container.read(songsProvider.notifier);
      await songs.add(7, 'my.song.mp3', content());
      final added = container.read(songsProvider).value!.single;
      expect(added.title, 'my.song');
      expect(File('${folder.path}/7.mp3').readAsBytesSync(), [1, 2]);
      await songs.remove(added);
      expect(container.read(songsProvider).value, isEmpty);
      expect(folder.listSync(), isEmpty);
    });

    test('leave nothing behind when adding fails', () async {
      final songs = container.read(songsProvider.notifier);
      await expectLater(
        songs.add(1, 'a.mp3', Stream.error(Exception('unreadable'))),
        throwsException,
      );
      preferences.failWrites = true;
      await expectLater(songs.add(2, 'b.mp3', content()), throwsException);
      expect(folder.listSync(), isEmpty);
    });
  });
}
