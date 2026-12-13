import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/strings.dart';
import 'package:sequencer/theme.dart';

class SequencerGrid extends StatefulWidget {
  const SequencerGrid({super.key});

  @override
  State<SequencerGrid> createState() => _SequencerGridState();
}

class _SequencerGridState extends State<SequencerGrid>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  int? _playhead;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      final step = context.read<SequencerProvider>().audibleStep;
      if (step != _playhead) setState(() => _playhead = step);
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final sequencer = context.watch<SequencerProvider>();

    return Container(
      decoration: AppTheme.cardDecoration,
      child: Column(
        children: [
          for (var i = 0; i < sequencer.tracks.length; i++)
            _trackRow(s, sequencer, i),
        ],
      ),
    );
  }

  Widget _trackRow(Strings s, SequencerProvider sequencer, int index) {
    final track = sequencer.tracks[index];

    return SizedBox(
      height: 44,
      child: Row(
        children: [
          SizedBox(
            width: 148,
            child: Row(
              children: [
                const SizedBox(width: 10),
                SizedBox(
                  width: 52,
                  child: Text(
                    s.track(index),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: track.volume,
                    onChanged: (volume) =>
                        sequencer.setTrackVolume(index, volume),
                  ),
                ),
              ],
            ),
          ),
          for (var step = 0; step < track.steps.length; step++)
            Expanded(child: _stepCell(sequencer, index, step)),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _stepCell(SequencerProvider sequencer, int track, int step) {
    final active = sequencer.tracks[track].steps[step];
    final accented = sequencer.tracks[track].accents[step];
    final color = accented
        ? AppTheme.stepAccent
        : active
        ? AppTheme.stepActive
        : AppTheme.stepInactive;

    return GestureDetector(
      onTap: () => sequencer.toggleStep(track, step),
      onLongPress: () => sequencer.toggleAccent(track, step),
      onSecondaryTap: () => sequencer.toggleAccent(track, step),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: step == _playhead
              ? Border.all(color: AppTheme.stepPlayhead, width: 1.6)
              : null,
        ),
      ),
    );
  }
}
