import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/services/grade.dart';
import 'package:sequencer/theme.dart';

class ResultDialog extends StatelessWidget {
  const ResultDialog({
    super.key,
    required this.grade,
    required this.maxPoints,
    required this.gained,
  });

  final Grade grade;
  final int maxPoints;
  final int gained;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final rows = grade.rows;

    return AlertDialog(
      title: Text(s.result),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < rows.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(s.measure(i), style: AppTheme.sectionLabel),
                    ),
                    _Badge(s.gradeLevel(rows[i].$2), rows[i].$2),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              s.score(grade.points(maxPoints), maxPoints),
              style: AppTheme.sectionLabel,
            ),
            const SizedBox(height: 4),
            Text(
              gained > 0 ? s.gained(gained) : s.noNewPoints,
              style: AppTheme.valueLabel,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.close),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.level);

  final String text;
  final GradeLevel level;

  @override
  Widget build(BuildContext context) {
    final color = switch (level) {
      GradeLevel.correct => AppTheme.success,
      GradeLevel.close => AppTheme.knobSwing,
      GradeLevel.wrong => AppTheme.danger,
    };

    return Container(
      width: 96,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
