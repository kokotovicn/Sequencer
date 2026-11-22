const lowestKey = 60;
const highestKey = 84;

const pitchNames = [
  'C',
  'D♭',
  'D',
  'E♭',
  'E',
  'F',
  'G♭',
  'G',
  'A♭',
  'A',
  'B♭',
  'B',
];

String noteName(int key) {
  int pitch = key % 12;
  int octave = (key ~/ 12) - 1;
  return '${pitchNames[pitch]}$octave';
}

class Note {
  Note({
    required this.id,
    required this.key,
    required this.start,
    required this.duration,
  });

  final String id;
  int key;
  double start;
  double duration;

  double get end => start + duration;

  Note copy() {
    return Note(id: id, key: key, start: start, duration: duration);
  }

  Map<String, Object?> toJson() {
    return {'key': key, 'startStep': start, 'duration': duration};
  }

  static Note? fromJson(String id, Map json, int steps) {
    final key = json['key'];
    final start = json['startStep'];
    final duration = json['duration'];
    if (key is! int || start is! num || duration is! num) return null;
    if (key < lowestKey || key > highestKey) return null;
    if (start < 0 || duration <= 0 || start + duration > steps) return null;
    return Note(
      id: id,
      key: key,
      start: start.toDouble(),
      duration: duration.toDouble(),
    );
  }
}
