import 'package:flutter/foundation.dart';
import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/note.dart';
import 'package:sequencer/models/track.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/transport.dart';

import 'dart:math';

class SequencerProvider extends ChangeNotifier {
  SequencerProvider(this._engine) {
    _transport = Transport(() => _engine.framesProduced);
    _engine.onChunk = _scheduleChunk;

    for (int i = 0; i < layers; i++) {
      _engine.selectPreset(i, instruments[0].$2);
    }
  }

  final AudioEngine _engine;
  late final Transport _transport;

  final List<Track> tracks = [
    Track(trackNames[0], 16),
    Track(trackNames[1], 16),
    Track(trackNames[2], 16),
    Track(trackNames[3], 16),
  ];
  final List<List<Note>> noteLayers = List<List<Note>>.generate(
    layers,
    (_) => [],
  );

  final List<int> layerInstruments = List<int>.generate(layers, (_) => 0);

  final List<int> layerVolume = List<int>.generate(layers, (_) => 127);
  final List<bool> layerMuted = List<bool>.generate(layers, (_) => false);

  final _random = Random();

  int _mySlot = 0;
  double _accentVolume = 1.5;
  int _scale = 0;

  int get mySlot => _mySlot;
  double get accentVolume => _accentVolume;
  int get scale => _scale;
  int get instrument => layerInstruments[_mySlot];

  List<Note> get notes => noteLayers[_mySlot];
  int? get audibleStep => _transport.stepAt(_engine.framesConsumed);

  bool get isPlaying => _transport.isPlaying;
  double get bpm => _transport.bpm;
  double get swing => _transport.swing;
  int get steps => _transport.steps;

  set bpm(double value) {
    _transport.bpm = value;
    notifyListeners();
  }

  set swing(double value) {
    _transport.swing = value;
    notifyListeners();
  }

  set steps(int value) {
    for (final track in tracks) {
      track.resize(value);
    }
    notes.removeWhere((note) => note.start >= value);
    for (final note in notes) {
      if (note.end > value) note.duration = value - note.start;
    }
    _transport.steps = value;
    notifyListeners();
  }

  set accentVolume(double value) {
    _accentVolume = value;
    notifyListeners();
  }

  set scale(int value) {
    _scale = value;
    notifyListeners();
  }

  set mySlot(int value) {
    _mySlot = value;
    notifyListeners();
  }

  set instrument(int value) {
    layerInstruments[_mySlot] = value;
    _engine.selectPreset(_mySlot, instruments[layerInstruments[_mySlot]].$2);
    notifyListeners();
  }

  void play() {
    if (isPlaying) return;
    _transport.start(_engine.framesProduced);
    notifyListeners();
  }

  void stop() {
    _transport.stop();
    _engine.allNotesOff();
    notifyListeners();
  }

  void toggleStep(int track, int step) {
    tracks[track].toggleStep(step);
    notifyListeners();
  }

  void toggleAccent(int track, int step) {
    tracks[track].toggleAccent(step);
    notifyListeners();
  }

  void setTrackVolume(int track, double volume) {
    tracks[track].volume = volume;
    notifyListeners();
  }

  void setLayerVolume(int layer, int volume) {
    layerVolume[layer] = volume.clamp(0, 127);
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void toggleLayerMute(int layer) {
    layerMuted[layer] = !layerMuted[layer];
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void resetLayerMix(int layer) {
    if (layerVolume[layer] == 127 && !layerMuted[layer]) return;
    layerVolume[layer] = 127;
    layerMuted[layer] = false;
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void _sendLayerVolume(int layer) {
    _engine.setChannelVolume(layer, layerMuted[layer] ? 0 : layerVolume[layer]);
  }

  Note? noteAt(int key, double position) {
    for (final note in notes) {
      if (note.key == key && position >= note.start && position < note.end) {
        return note;
      }
    }
    return null;
  }

  void addNote(int key, double start, {double duration = 1}) {
    final clampedStart = start.clamp(0.0, steps - duration);
    if (notes.any((note) => note.key == key && note.start == clampedStart)) {
      return;
    }
    notes.add(
      Note(
        id: 'n${DateTime.now().microsecondsSinceEpoch}${_random.nextInt(1000)}',
        key: key,
        start: clampedStart,
        duration: duration,
      ),
    );
    notifyListeners();
  }

  void moveNote(Note note, int key, double start) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    note.key = key;
    note.start = start.clamp(0.0, steps - note.duration);
    notifyListeners();
  }

  void resizeNote(Note note, double duration) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    note.duration = duration.clamp(0.25, steps - note.start);
    notifyListeners();
  }

  void removeNote(Note note) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    notes.remove(note);
    notifyListeners();
  }

  void preview(int key) {
    final frame = _engine.framesProduced;
    _engine.noteOn(_mySlot, key, frame, 120);
    _engine.noteOff(_mySlot, key, frame + sampleRate ~/ 5);
  }

  void _scheduleChunk(int chunkStart, int chunkEnd) {
    _scheduleRange(
      _transport,
      tracks,
      noteLayers,
      _accentVolume,
      chunkStart,
      chunkEnd,
    );
  }

  void _scheduleRange(
    Transport transport,
    List<Track> tracks,
    List<List<Note>> layers,
    double accentVolume,
    int chunkStart,
    int chunkEnd,
  ) {
    for (int step = 0; step < transport.steps; step++) {
      final frame = transport.frameInChunk(
        step.toDouble(),
        chunkStart,
        chunkEnd,
      );
      if (frame != null) _scheduleDrums(tracks, accentVolume, step, frame);
    }

    for (int layer = 0; layer < layers.length; layer++) {
      for (final note in layers[layer]) {
        final frame = transport.frameInChunk(note.end, chunkStart, chunkEnd);
        if (frame != null) _engine.noteOff(layer, note.key, frame);
      }
    }

    for (int layer = 0; layer < layers.length; layer++) {
      for (final note in layers[layer]) {
        final frame = transport.frameInChunk(note.start, chunkStart, chunkEnd);
        if (frame != null) _engine.noteOn(layer, note.key, frame, 120);
      }
    }
  }

  void _scheduleDrums(
    List<Track> tracks,
    double accentVolume,
    int step,
    int frame,
  ) {
    for (int track = 0; track < tracks.length; track++) {
      if (tracks[track].steps[step]) {
        final accent = tracks[track].accents[step] ? accentVolume : 1;
        _engine.drumHit(track, frame, volume: tracks[track].volume * accent);
      }
    }
  }
}
