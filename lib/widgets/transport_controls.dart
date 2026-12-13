import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/theme.dart';

const stepCounts = [8, 16, 32];

class TransportControls extends StatelessWidget {
  const TransportControls({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AppTheme.cardDecoration,
      child: const Row(children: [PlayButton(), Spacer(), StepCountDropdown()]),
    );
  }
}

class PlayButton extends StatelessWidget {
  const PlayButton({super.key});

  @override
  Widget build(BuildContext context) {
    final sequencer = context.watch<SequencerProvider>();

    return GestureDetector(
      onTap: sequencer.isPlaying ? sequencer.stop : sequencer.play,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: AppTheme.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          sequencer.isPlaying ? Icons.stop : Icons.play_arrow,
          color: Colors.white,
        ),
      ),
    );
  }
}

class StepCountDropdown extends StatelessWidget {
  const StepCountDropdown({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final sequencer = context.watch<SequencerProvider>();

    return DropdownButton<int>(
      value: sequencer.steps,
      underline: const SizedBox.shrink(),
      items: [
        for (final count in stepCounts)
          DropdownMenuItem(value: count, child: Text(s.steps(count))),
      ],
      onChanged: (count) {
        if (count != null) sequencer.steps = count;
      },
    );
  }
}
