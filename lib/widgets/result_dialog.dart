import 'package:flutter/material.dart';
import 'package:sequencer/services/grade.dart';
import 'package:sequencer/theme.dart';

String _points(int n) => n == 1 ? '1 point' : '$n points';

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
    final rows = grade.rows;

    return AlertDialog(
      title: const Text('Result'),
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
                      child: Text(rows[i].$1, style: AppTheme.sectionLabel),
                    ),
                    _Badge(rows[i].$2),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              '${grade.points(maxPoints)} / ${_points(maxPoints)}',
              style: AppTheme.sectionLabel,
            ),
            const SizedBox(height: 4),
            Text(
              gained > 0 ? '+${_points(gained)}' : 'No new points',
              style: AppTheme.valueLabel,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.level);

  final GradeLevel level;

  @override
  Widget build(BuildContext context) {
    final color = switch (level) {
      GradeLevel.correct => AppTheme.success,
      GradeLevel.close => AppTheme.knobSwing,
      GradeLevel.wrong => AppTheme.danger,
    };
    final text = switch (level) {
      GradeLevel.correct => 'Correct',
      GradeLevel.close => 'Close',
      GradeLevel.wrong => 'Wrong',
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
