import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/note.dart';
import 'package:sequencer/models/scale.dart';
import 'package:sequencer/models/track.dart';

class Pattern {
  Pattern({
    required this.name,
    required this.tracks,
    required this.notes,
    required this.bpm,
    required this.swing,
    required this.accentVolume,
    required this.instrument,
    required this.steps,
    required this.scale,
  });

  Pattern.empty(this.name)
    : tracks = [for (final trackName in trackNames) Track(trackName, 16)],
      notes = [],
      bpm = 120,
      swing = 0.5,
      accentVolume = 1.5,
      instrument = 0,
      steps = 16,
      scale = 0;

  factory Pattern.fromJson(String name, Map json) {
    final steps = json['stepCount'] as int;
    final tracks = json['tracks'];
    final notes = <Note>[];
    final notesJson = json['notes'];
    if (notesJson is Map) {
      for (final entry in notesJson.entries) {
        final value = entry.value;
        if (value is Map) {
          final note = Note.fromJson('${entry.key}', value, steps);
          if (note != null) notes.add(note);
        }
      }
    }
    final instrument = _number(json['instrument'], 0).toInt();
    final scale = _number(json['scale'], 0).toInt();

    return Pattern(
      name: name,
      tracks: [
        for (var i = 0; i < trackNames.length; i++)
          Track.fromJson(
            trackNames[i],
            steps,
            tracks is Map ? tracks['t$i'] : null,
          ),
      ],
      notes: notes,
      bpm: _number(json['bpm'], 120).toDouble(),
      swing: _number(json['swing'], 50) / 100,
      accentVolume: _number(json['accentVolume'], 1.5).toDouble(),
      instrument: instrument >= 0 && instrument < instruments.length
          ? instrument
          : 0,
      steps: steps,
      scale: scale >= 0 && scale < scaleNames.length ? scale : 0,
    );
  }

  final String name;
  final List<Track> tracks;
  final List<Note> notes;
  final double bpm;
  final double swing;
  final double accentVolume;
  final int instrument;
  final int steps;
  final int scale;

  bool get isEmpty =>
      notes.isEmpty && tracks.every((track) => !track.steps.contains(true));

  Map<String, Object?> toJson() => {
    'bpm': bpm,
    'swing': swing * 100,
    'accentVolume': accentVolume,
    'instrument': instrument,
    'stepCount': steps,
    'scale': scale,
    'tracks': {
      for (var i = 0; i < tracks.length; i++) 't$i': tracks[i].toJson(),
    },
    'notes': {for (final note in notes) note.id: note.toJson()},
  };
}

num _number(Object? value, num fallback) => value is num ? value : fallback;

class SongItem {
  SongItem(this.pattern);

  final Pattern pattern;
  int repeats = 1;
}
