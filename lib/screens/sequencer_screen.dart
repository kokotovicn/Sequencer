import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/widgets/pattern_memory.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/knob.dart';
import 'package:sequencer/widgets/sequencer_grid.dart';
import 'package:sequencer/widgets/transport_controls.dart';

class SequencerScreen extends StatelessWidget {
  const SequencerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TransportControls(),
          SizedBox(height: 14),
          _KnobRow(),
          SizedBox(height: 14),
          PatternMemory(),
          SizedBox(height: 14),
          SequencerGrid(),
        ],
      ),
    );
  }
}

class _KnobRow extends StatelessWidget {
  const _KnobRow();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final sequencer = context.watch<SequencerProvider>();

    return Row(
      children: [
        Expanded(
          child: Knob(
            label: s.tempo,
            text: '${sequencer.bpm.round()}',
            value: sequencer.bpm,
            min: 40,
            max: 240,
            color: AppTheme.knobTempo,
            onChanged: (value) => sequencer.bpm = value,
            onChangeEnd: (_) => sequencer.shareSettings(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Knob(
            label: s.swing,
            text: '${(sequencer.swing * 100).toStringAsFixed(1)}%',
            value: sequencer.swing,
            min: 0.5,
            max: 0.75,
            color: AppTheme.knobSwing,
            onChanged: (value) => sequencer.swing = value,
            onChangeEnd: (_) => sequencer.shareSettings(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Knob(
            label: s.accent,
            text: '${sequencer.accentVolume.toStringAsFixed(1)}x',
            value: sequencer.accentVolume,
            min: 1,
            max: 2,
            color: AppTheme.knobAccent,
            onChanged: (value) => sequencer.accentVolume = value,
            onChangeEnd: (_) => sequencer.shareSettings(),
          ),
        ),
      ],
    );
  }
}
