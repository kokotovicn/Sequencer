import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/shared_pattern.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/effort_dialog.dart';
import 'package:sequencer/widgets/result_dialog.dart';

class ExerciseBar extends StatelessWidget {
  const ExerciseBar({super.key});

  Future<void> _submit(BuildContext context, SharedPattern exercise) async {
    if (context.read<SequencerProvider>().snapshot('').isEmpty) return;
    final result = await context.read<ExerciseProvider>().submit();

    if (!context.mounted) return;
    if (result == null) return;

    final (grade, gained) = result;
    await showDialog<void>(
      context: context,
      builder: (_) => ResultDialog(
        grade: grade,
        maxPoints: exercise.level.maxPoints,
        gained: gained,
      ),
    );
  }

  Future<void> _exit(BuildContext context) async {
    final exercises = context.read<ExerciseProvider>();
    if (!exercises.asksEffort) {
      exercises.exit();
      return;
    }
    final effort = await showEffortDialog(context);
    exercises.exit(effort: effort);
  }

  @override
  Widget build(BuildContext context) {
    final exercises = context.watch<ExerciseProvider>();
    final exercise = exercises.active;
    if (exercise == null) return const SizedBox.shrink();
    final s = context.watch<LanguageProvider>().strings;
    final playingTarget = context.select<SequencerProvider, bool>(
      (sequencer) => sequencer.isPlayingTarget,
    );
    final online = context.select<ConnectionProvider, bool>(
      (connection) => connection.online,
    );
    final sequencer = context.read<SequencerProvider>();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.title, style: AppTheme.sectionLabel),
                if (exercise.description.isNotEmpty)
                  Text(
                    exercise.description,
                    style: AppTheme.valueLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: playingTarget
                ? sequencer.stop
                : () => sequencer.playTarget(exercise.pattern),
            icon: Icon(playingTarget ? Icons.stop : Icons.hearing),
            label: Text(playingTarget ? s.stopTarget : s.playTarget),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: exercises.submitting || !online
                ? null
                : () => _submit(context, exercise),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.success),
            icon: const Icon(Icons.check),
            label: Text(s.submit),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _exit(context),
            child: Text(s.exitExercise),
          ),
        ],
      ),
    );
  }
}
