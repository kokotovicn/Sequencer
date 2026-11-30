import 'package:flutter/material.dart';
import 'package:sequencer/screens/piano_roll_screen.dart';
import 'package:sequencer/screens/sequencer_screen.dart';
import 'package:sequencer/screens/song_mode_screen.dart';
import 'package:sequencer/widgets/view_selector.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppView _view = AppView.sequencer;

  @override
  Widget build(BuildContext context) {
    const views = [AppView.sequencer, AppView.pianoRoll, AppView.songMode];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ViewSelector(
              views: views,
              current: _view,
              onChanged: (v) => setState(() => _view = v),
            ),
            Expanded(
              child: switch (_view) {
                AppView.pianoRoll => const PianoRollScreen(),
                AppView.songMode => const SongModeScreen(),
                _ => const SequencerScreen(),
              },
            ),
          ],
        ),
      ),
    );
  }
}
