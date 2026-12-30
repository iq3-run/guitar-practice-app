import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:guitar_practice/core/keep_screen_on.dart';
import 'package:guitar_practice/features/metronome/metronome_controller.dart';
import 'package:guitar_practice/features/metronome/metronome_screen.dart';
import 'package:guitar_practice/features/practice/practice_screen.dart';
import 'package:guitar_practice/features/songs/songs_screen.dart';
import 'package:guitar_practice/features/tuner/tuner_screen.dart';
import 'package:material_ui/material_ui.dart';

const _tunerTab = 1;

class HomeScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(metronomeProvider.notifier).stop(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int tab) {
    // The tuner would hear the clicks.
    if (tab == _tunerTab) ref.read(metronomeProvider.notifier).stop();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) => KeepScreenOn(
    active: ref.watch(metronomeProvider) == MetronomeState.playing,
    child: Scaffold(
      // Only the visible tab exists, so the microphone is off elsewhere.
      body: switch (_tab) {
        0 => const PracticeScreen(),
        _tunerTab => const TunerScreen(),
        2 => const MetronomeScreen(),
        _ => const SongsScreen(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.checklist), label: '練習'),
          NavigationDestination(icon: Icon(Icons.graphic_eq), label: 'チューナー'),
          NavigationDestination(icon: Icon(Icons.av_timer), label: 'メトロノーム'),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            label: '曲',
          ),
        ],
      ),
    ),
  );
}
