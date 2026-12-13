import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/providers/song_provider.dart';
import 'package:sequencer/models/pattern.dart';
import 'package:sequencer/strings.dart';
import 'package:sequencer/theme.dart';

class SongModeScreen extends StatelessWidget {
  const SongModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final song = context.watch<SongProvider>();
    final memory = context.watch<PatternProvider>();
    final sequencer = context.watch<SequencerProvider>();
    final position = sequencer.songPosition;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration,
            child: Row(
              children: [
                FilledButton.icon(
                  onPressed: position != null
                      ? sequencer.stop
                      : song.songItems.isEmpty
                      ? null
                      : () => sequencer.playSong(song.playlist()),
                  icon: Icon(position != null ? Icons.stop : Icons.play_arrow),
                  label: Text(position != null ? s.stop : s.playSong),
                ),
                const SizedBox(width: 16),
                if (position != null)
                  Text(
                    s.playingSong(
                      position + 1,
                      sequencer.songLength,
                      sequencer.songPatternName!,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.patternsLabel, style: AppTheme.sectionLabel),
                const SizedBox(height: 10),
                if (memory.patterns.isEmpty)
                  Text(s.savePatternsFirst)
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final pattern in memory.patterns)
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(pattern.name),
                          onPressed: () => song.add(SongItem(pattern)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.arrangement, style: AppTheme.sectionLabel),
                const SizedBox(height: 10),
                if (song.songItems.isEmpty)
                  Text(s.tapToAdd)
                else
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    onReorderItem: song.move,
                    children: [
                      for (var i = 0; i < song.songItems.length; i++)
                        _itemRow(s, song, memory, i),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemRow(
    Strings s,
    SongProvider song,
    PatternProvider memory,
    int index,
  ) {
    final item = song.songItems[index];
    final exists = memory.patterns.contains(item.pattern);

    return ListTile(
      key: ObjectKey(item),
      leading: Text('${index + 1}'),
      title: Text(exists ? item.pattern.name : s.deleted(item.pattern.name)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: () => song.setRepeats(index, item.repeats - 1),
          ),
          Text('×${item.repeats}'),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => song.setRepeats(index, item.repeats + 1),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => song.remove(index),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}
