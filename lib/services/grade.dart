import 'dart:math';

import 'package:sequencer/models/pattern.dart';

const _gridSteps = 32;

enum GradeLevel { correct, close, wrong }

class Grade {
  Grade(
    this.rhythm,
    this.accents,
    this.melody,
    this.tempo,
    this.swing,
    this.accentVolume,
  );

  final double rhythm;
  final double accents;
  final double melody;
  final double tempo;
  final double swing;
  final double accentVolume;

  GradeLevel get rhythmLevel => _overlapLevel(rhythm);

  GradeLevel get accentsLevel => _overlapLevel(accents);

  GradeLevel get melodyLevel => _overlapLevel(melody);

  GradeLevel get tempoLevel => _rangeLevel(tempo, 0.03, 0.08);

  GradeLevel get swingLevel => _rangeLevel(swing, 8, 18);

  GradeLevel get accentVolumeLevel => _rangeLevel(accentVolume, 1, 2);

  List<(String, GradeLevel)> get rows {
    return [
      ('Rhythm', rhythmLevel),
      ('Accents', accentsLevel),
      ('Melody', melodyLevel),
      ('Tempo', tempoLevel),
      ('Swing', swingLevel),
      ('Accent volume', accentVolumeLevel),
    ];
  }

  int points(int maxPoints) {
    int sum = 0;
    for (final (_, level) in rows) {
      if (level == GradeLevel.correct) sum += 2;
      if (level == GradeLevel.close) sum += 1;
    }
    return (maxPoints * sum / (2 * rows.length)).round();
  }

  Map<String, String> get levels => {
    'rhythm': rhythmLevel.name,
    'accents': accentsLevel.name,
    'melody': melodyLevel.name,
    'tempo': tempoLevel.name,
    'swing': swingLevel.name,
    'accentVolume': accentVolumeLevel.name,
  };
}

Grade gradeAttempt(Pattern attempt, Pattern target) {
  return Grade(
    _overlap(_cells(attempt, false), _cells(target, false)),
    _overlap(_cells(attempt, true), _cells(target, true)),
    _overlap(_noteStarts(attempt), _noteStarts(target)),
    (attempt.bpm - target.bpm).abs() / target.bpm,
    (attempt.swing - target.swing).abs() * 30000 / target.bpm,
    (20 * log(attempt.accentVolume / target.accentVolume) / ln10).abs(),
  );
}

Set<int> _cells(Pattern pattern, bool accentedOnly) {
  Set<int> cells = {};
  for (int t = 0; t < pattern.tracks.length; t++) {
    for (int s = 0; s < pattern.steps; s++) {
      final track = pattern.tracks[t];
      if (track.steps[s]) {
        if (accentedOnly && !track.accents[s]) continue;
        cells.add(t * _gridSteps + s);
      }
    }
  }
  return cells;
}

Set<int> _noteStarts(Pattern pattern) {
  Set<int> noteStarts = {};
  for (int r = 0; r < pattern.notes.length; r++) {
    final note = pattern.notes[r];
    noteStarts.add(note.key * _gridSteps + note.start.floor());
  }
  return noteStarts;
}

double _overlap(Set<int> attempts, Set<int> target) {
  if (attempts.isEmpty && target.isEmpty) return 1.0;
  final intersection = attempts.intersection(target);
  return 2 * intersection.length / (attempts.length + target.length);
}

GradeLevel _overlapLevel(double value) {
  if (value >= 0.9) return GradeLevel.correct;
  if (value >= 0.6) return GradeLevel.close;
  return GradeLevel.wrong;
}

GradeLevel _rangeLevel(double value, double correct, double close) {
  if (value <= correct) return GradeLevel.correct;
  if (value <= close) return GradeLevel.close;
  return GradeLevel.wrong;
}
