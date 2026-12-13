import 'exercise_level.dart';
import 'pattern.dart';

class SharedPattern {
  final String id;
  final String title;
  final String description;
  final ExerciseLevel level;
  final Pattern pattern;
  final String byUid;
  final String byName;

  SharedPattern(
    this.id,
    this.title,
    this.description,
    this.level,
    this.pattern,
    this.byUid,
    this.byName,
  );
}
