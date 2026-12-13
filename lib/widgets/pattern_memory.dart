import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/strings.dart';
import 'package:sequencer/theme.dart';

class PatternMemory extends StatelessWidget {
  const PatternMemory({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final memory = context.watch<PatternProvider>();
    final sequencer = context.read<SequencerProvider>();
    final selected = memory.selected;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(s.patternMemory, style: AppTheme.sectionLabel),
              const Spacer(),
              FilledButton(
                onPressed: selected == null
                    ? null
                    : () => memory.update(
                        sequencer.snapshot(memory.patterns[selected].name),
                      ),
                child: Text(s.update),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () async {
                  final name = await _askName(context, s);
                  if (name == null) return;
                  final trimmed = name.trim().isEmpty
                      ? s.defaultPatternName
                      : name.trim();
                  memory.save(sequencer.snapshot(memory.buildName(trimmed)));
                },
                child: Text(s.saveAs),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  sequencer.clear();
                  memory.deselect();
                },
                child: Text(s.newPattern),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (memory.patterns.isEmpty)
            Text(
              s.noSavedPatterns,
              style: const TextStyle(color: AppTheme.textSecondary),
            )
          else
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: memory.patterns.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) =>
                    _card(context, s, memory, sequencer, index),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    Strings s,
    PatternProvider memory,
    SequencerProvider sequencer,
    int index,
  ) {
    final pattern = memory.patterns[index];
    final isSelected = index == memory.selected;

    return GestureDetector(
      onTap: () {
        memory.select(index);
        sequencer.load(pattern);
      },
      child: Container(
        width: 120,
        padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary.withValues(alpha: 0.12)
              : AppTheme.pageBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    pattern.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${pattern.bpm.round()} BPM',
                    style: AppTheme.valueLabel,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: () async {
                if (await _confirmDelete(context, s, pattern.name)) {
                  memory.delete(index);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askName(BuildContext context, Strings s) {
    var name = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.savePatternAs),
        content: TextField(
          autofocus: true,
          decoration: InputDecoration(labelText: s.name),
          onChanged: (value) => name = value,
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, name),
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    Strings s,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.deletePattern),
        content: Text(s.confirmDelete(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
