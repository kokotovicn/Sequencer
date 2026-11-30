import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/theme.dart';

class PatternMemory extends StatelessWidget {
  const PatternMemory({super.key});

  @override
  Widget build(BuildContext context) {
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
              const Text('PATTERN MEMORY', style: AppTheme.sectionLabel),
              const Spacer(),
              FilledButton(
                onPressed: selected == null
                    ? null
                    : () => memory.update(
                        sequencer.snapshot(memory.patterns[selected].name),
                      ),
                child: const Text('Update'),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () async {
                  final name = await _askName(context);
                  if (name == null) return;
                  final trimmed = name.trim().isEmpty
                      ? 'Pattern'
                      : name.trim();
                  memory.save(sequencer.snapshot(memory.buildName(trimmed)));
                },
                child: const Text('Save As'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  sequencer.clear();
                  memory.deselect();
                },
                child: const Text('New'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (memory.patterns.isEmpty)
            const Text(
              'No saved patterns yet.',
              style: TextStyle(color: AppTheme.textSecondary),
            )
          else
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: memory.patterns.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) =>
                    _card(context, memory, sequencer, index),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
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
                if (await _confirmDelete(context, pattern.name)) {
                  memory.delete(index);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askName(BuildContext context) {
    var name = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Save pattern as'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          onChanged: (value) => name = value,
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, name),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete pattern'),
        content: Text('Delete "$name"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
