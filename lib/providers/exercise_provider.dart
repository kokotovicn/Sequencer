import 'package:flutter/foundation.dart';
import 'package:sequencer/models/pattern.dart';
import 'package:sequencer/models/shared_pattern.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/services/grade.dart';

class ExerciseProvider extends ChangeNotifier {
  ExerciseProvider(this._sequencer, this._classroom);

  final SequencerProvider _sequencer;
  final ClassroomProvider _classroom;

  SharedPattern? _active;
  Pattern? _saved;
  bool _submitting = false;
  bool _submitted = false;

  SharedPattern? get active => _active;
  bool get submitting => _submitting;
  bool get asksEffort => _submitted && !_classroom.rated(_active!.id);

  void enter(SharedPattern exercise) {
    _saved = _sequencer.snapshot('');
    _sequencer.stop();
    _sequencer.load(Pattern.empty(''));
    _active = exercise;
    _submitted = false;
    notifyListeners();
  }

  Future<(Grade, int)?> submit() async {
    final exercise = _active!;
    final attempt = _sequencer.snapshot('');
    final grade = gradeAttempt(attempt, exercise.pattern);

    _submitting = true;
    notifyListeners();
    final gained = await _classroom.submitPoints(exercise, attempt, grade);
    _submitting = false;
    notifyListeners();

    if (gained == null) return null;
    _submitted = true;
    return (grade, gained);
  }

  void exit({int? effort}) {
    if (effort != null) _classroom.submitEffort(_active!, effort);
    _sequencer.stop();
    _sequencer.load(_saved!);
    _saved = null;
    _active = null;
    _submitted = false;
    notifyListeners();
  }
}
