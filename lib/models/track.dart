const trackNames = ['Kick', 'Snare', 'Hi-hat', 'Bass'];

class Track {
  Track(this.name, int stepCount)
    : steps = List.filled(stepCount, false),
      accents = List.filled(stepCount, false);

  factory Track.fromJson(String name, int stepCount, Object? json) {
    final track = Track(name, stepCount);
    if (json is! Map) return track;
    final steps = json['steps'];
    final accents = json['accents'];
    for (var i = 0; i < stepCount; i++) {
      track.steps[i] = steps is Map && steps['s$i'] == true;
      track.accents[i] =
          track.steps[i] && accents is Map && accents['s$i'] == true;
    }
    final volume = json['volume'];
    if (volume is num) track.volume = volume.toDouble();
    return track;
  }

  final String name;
  List<bool> steps;
  List<bool> accents;
  double volume = 1.0;

  void toggleStep(int index) {
    steps[index] = !steps[index];
    if (!steps[index]) accents[index] = false;
  }

  void toggleAccent(int index) {
    accents[index] = !accents[index];
  }

  void resize(int stepCount) {
    steps = [for (var i = 0; i < stepCount; i++) i < steps.length && steps[i]];
    accents = [
      for (var i = 0; i < stepCount; i++) i < accents.length && accents[i],
    ];
  }

  Track copy() {
    final copy = Track(name, steps.length);
    copy.steps = List.from(steps);
    copy.accents = List.from(accents);
    copy.volume = volume;
    return copy;
  }

  Map<String, Object?> toJson() => {
    'steps': {for (var i = 0; i < steps.length; i++) 's$i': steps[i]},
    'accents': {for (var i = 0; i < accents.length; i++) 's$i': accents[i]},
    'volume': volume,
  };
}
